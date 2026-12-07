import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {db} from "../lib/admin";
import {denied, notFound, precondition} from "../lib/errors";
import {requireCaller} from "../lib/guards";
import {addOrderEvent, readNextOrderNumber} from "../lib/orderOps";
import {asObject, str} from "../lib/validate";
import {percentOf} from "../domain/money";

/**
 * Cliente aceita o orçamento: cria o pedido da encomenda (type=custom) e deixa o sinal a pagar.
 * O sinal e o saldo são cobrados por createPayment.
 */
export const acceptQuote = onCall(async (req) => {
  const caller = requireCaller(req);
  const d = asObject(req.data);
  const requestId = str(d.requestId, "requestId", {max: 128});
  const termsVersion = str(d.termsVersion, "termsVersion", {max: 40});

  const reqRef = db.doc(`customRequests/${requestId}`);
  const orderRef = db.collection("orders").doc();

  let expired = false;
  const out = await db.runTransaction(async (tx) => {
    const [snap, settingsSnap, counter] = await Promise.all([
      tx.get(reqRef), tx.get(db.doc("settings/public")), readNextOrderNumber(tx),
    ]);
    const r = snap.data();
    if (!snap.exists || !r) throw notFound("Encomenda não encontrada.");
    if (r.userId !== caller.uid) throw denied();
    if (r.status !== "quoted" || !r.quote) throw precondition("Não há orçamento aberto nesta encomenda.");

    const quote = r.quote as {amountCents: number; depositPercent: number; validUntil: Timestamp};
    if (quote.validUntil.toMillis() < Date.now()) {
      tx.update(reqRef, {status: "expired", updatedAt: FieldValue.serverTimestamp()});
      expired = true;
      return null;
    }
    const required = settingsSnap.data()?.termsVersion as string | undefined;
    if (required && required !== termsVersion) throw precondition("Os termos mudaram. Recarregue a página e aceite novamente.");

    const depositCents = percentOf(quote.amountCents, quote.depositPercent);
    tx.set(counter.ref, {value: counter.next});
    tx.set(orderRef, {
      number: counter.next,
      userId: caller.uid,
      type: "custom",
      status: "pending_payment",
      items: [{
        productId: null, name: `Encomenda: ${r.spec?.pieceType ?? "peça personalizada"}`, imageUrl: null,
        unitCents: quote.amountCents, qty: 1, trackStock: false,
      }],
      subtotalCents: quote.amountCents,
      shippingCents: 0, // entrega combinada pelo chat da encomenda
      discountCents: 0,
      totalCents: quote.amountCents,
      depositCents,
      paidCents: 0,
      shipping: {method: "delivery", address: null, estimatedDays: null, trackingCode: null},
      payerSnapshot: {name: r.contact?.name ?? "", email: r.contact?.email ?? caller.email, phone: r.contact?.phone ?? ""},
      customRequestId: requestId,
      expiresAt: null, // encomenda não expira sozinha; o cliente pode gerar um novo Pix quando quiser
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    addOrderEvent(tx, orderRef, {from: null, to: "pending_payment", actorUid: caller.uid, actorRole: caller.role, note: "Orçamento aceito"});
    tx.update(reqRef, {
      status: "accepted",
      orderId: orderRef.id,
      "quote.acceptedAt": FieldValue.serverTimestamp(),
      "quote.acceptedTermsVersion": termsVersion,
      updatedAt: FieldValue.serverTimestamp(),
    });
    return {orderId: orderRef.id, depositCents};
  });

  if (expired || !out) throw new HttpsError("failed-precondition", "O orçamento expirou. Peça um novo à loja.");
  return out;
});
