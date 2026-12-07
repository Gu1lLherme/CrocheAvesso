import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import {MP_ACCESS_TOKEN, REGION, WEBHOOK_URL} from "../config";
import {db} from "../lib/admin";
import {denied, notFound, precondition} from "../lib/errors";
import {requireCaller} from "../lib/guards";
import {asObject, oneOf, str} from "../lib/validate";
import {createPix} from "./mercadopago";

type Kind = "full" | "deposit" | "balance";

/**
 * Gera (ou reaproveita) o Pix do pedido. Valor decidido aqui, nunca pelo cliente:
 *  - pedido de estoque: total;  - encomenda: sinal, depois saldo (quando a peça está pronta).
 */
export const createPayment = onCall({secrets: [MP_ACCESS_TOKEN]}, async (req) => {
  const caller = requireCaller(req);
  const data = asObject(req.data);
  const orderId = str(data.orderId, "orderId", {max: 128});
  oneOf(data.method, "method", ["pix"] as const);

  const orderRef = db.doc(`orders/${orderId}`);
  const orderSnap = await orderRef.get();
  const order = orderSnap.data();
  if (!orderSnap.exists || !order) throw notFound("Pedido não encontrado.");
  if (order.userId !== caller.uid) throw denied();

  // ---- o que cobrar agora ----
  let kind: Kind;
  let amountCents: number;
  const total = order.totalCents as number;
  const paid = (order.paidCents as number) ?? 0;

  if (order.type === "custom") {
    const deposit = (order.depositCents as number) ?? total;
    if (paid < deposit) {
      if (order.status !== "pending_payment") throw precondition("Este pedido não aguarda pagamento do sinal.");
      kind = "deposit";
      amountCents = deposit - paid;
    } else if (paid < total) {
      const reqSnap = await db.doc(`customRequests/${order.customRequestId}`).get();
      if (reqSnap.data()?.status !== "ready") throw precondition("O saldo só pode ser pago quando a peça estiver pronta.");
      kind = "balance";
      amountCents = total - paid;
    } else {
      throw precondition("Este pedido já está pago.");
    }
  } else {
    if (order.status !== "pending_payment") throw precondition("Este pedido não aguarda pagamento.");
    kind = "full";
    amountCents = total;
  }

  // ---- reaproveita um Pix pendente e ainda válido ----
  const existing = await db.collection("payments").where("orderId", "==", orderId).where("status", "==", "pending").get();
  const reusable = existing.docs.find((d) => {
    const p = d.data();
    const exp = (p.pix?.expiresAt as Timestamp | undefined)?.toMillis() ?? 0;
    return p.kind === kind && p.amountCents === amountCents && exp > Date.now() + 60_000;
  });
  if (reusable) return {paymentId: reusable.id, reused: true};

  // ---- cria no Mercado Pago ----
  const storeSnap = await db.doc("settings/store").get();
  const minutes = Math.max(30, (storeSnap.data()?.pixExpirationMinutes as number | undefined) ?? 30);
  const expiresAt = new Date(Date.now() + minutes * 60_000);

  const payRef = db.collection("payments").doc();
  await payRef.set({
    orderId, userId: caller.uid, provider: "mercadopago", kind, method: "pix", status: "pending",
    amountCents, createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp(),
  });

  try {
    const [first, ...rest] = String(order.payerSnapshot?.name ?? "Cliente").trim().split(/\s+/);
    const cpfSnap = await db.doc(`users/${caller.uid}/private/profile`).get();
    const projectId = process.env.GCLOUD_PROJECT ?? "";
    const notificationUrl = WEBHOOK_URL.value() || `https://${REGION}-${projectId}.cloudfunctions.net/mpWebhook`;

    const mp = await createPix({
      paymentId: payRef.id,
      amountCents,
      description: `Crochê Avesso · Pedido #${order.number}`,
      email: (order.payerSnapshot?.email as string) || caller.email,
      firstName: first,
      lastName: rest.join(" ") || first,
      cpf: cpfSnap.data()?.cpf as string | undefined,
      expiresAt,
      notificationUrl,
    });

    const td = mp.point_of_interaction?.transaction_data;
    await payRef.update({
      providerPaymentId: String(mp.id),
      pix: {
        qrCode: td?.qr_code ?? null,
        qrCodeBase64: td?.qr_code_base64 ?? null,
        ticketUrl: td?.ticket_url ?? null,
        expiresAt: Timestamp.fromDate(expiresAt),
      },
      updatedAt: FieldValue.serverTimestamp(),
    });

    // Mantém o pedido reservado até o Pix vencer (+2 min de folga para o webhook).
    if (order.status === "pending_payment" && order.expiresAt) {
      const grace = Timestamp.fromMillis(expiresAt.getTime() + 2 * 60_000);
      if (grace.toMillis() > (order.expiresAt as Timestamp).toMillis()) await orderRef.update({expiresAt: grace});
    }
    logger.info("pix created", {orderId, paymentId: payRef.id, kind, amountCents});
    return {paymentId: payRef.id, reused: false};
  } catch (e) {
    await payRef.delete().catch(() => undefined);
    throw e;
  }
});
