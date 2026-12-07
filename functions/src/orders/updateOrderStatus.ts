import {FieldValue, QuerySnapshot} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import {db} from "../lib/admin";
import {audit} from "../lib/audit";
import {invalid, notFound, precondition} from "../lib/errors";
import {requireStaff} from "../lib/guards";
import {addOrderEvent, OrderItemDoc, prepareStockRestore} from "../lib/orderOps";
import {asObject, oneOf, str} from "../lib/validate";
import {canTransition, OrderStatus, STAFF_SETTABLE} from "../domain/orderStatus";
import {canTransitionRequest, RequestStatus} from "../domain/requestStatus";
import {cancelProviderPayments} from "../payments/mercadopago";

/** Equipe muda o status do pedido (somente transições válidas e destinos permitidos). */
export const updateOrderStatus = onCall({secrets: ["MP_ACCESS_TOKEN"]}, async (req) => {
  const caller = requireStaff(req);
  const data = asObject(req.data);
  const orderId = str(data.orderId, "orderId", {max: 128});
  const target = oneOf(data.status, "status", STAFF_SETTABLE) as OrderStatus;
  const tracking = str(data.trackingCode, "código de rastreio", {optional: true, max: 60});

  const ref = db.doc(`orders/${orderId}`);
  const providerIds = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const o = snap.data();
    if (!snap.exists || !o) throw notFound("Pedido não encontrado.");
    const from = o.status as OrderStatus;
    if (!canTransition(from, target)) throw precondition(`Não é possível ir de "${from}" para "${target}".`);

    const pickup = o.shipping?.method === "pickup";
    if (target === "ready_for_pickup" && !pickup) throw invalid("Este pedido é para entrega, não retirada.");
    if (target === "shipped" && pickup) throw invalid("Este pedido é para retirada. Use \"pronto para retirada\".");
    if ((target === "shipped" || target === "ready_for_pickup") && (o.paidCents as number) < (o.totalCents as number)) {
      throw precondition("Há saldo pendente neste pedido. Aguarde o pagamento antes de enviar.");
    }

    // leituras
    let restore: (() => void) | null = null;
    let pending: QuerySnapshot | null = null;
    if (target === "cancelled") {
      restore = await prepareStockRestore(tx, o.items as OrderItemDoc[]);
      pending = await tx.get(db.collection("payments").where("orderId", "==", orderId).where("status", "==", "pending"));
    }
    const reqRef = o.customRequestId ? db.doc(`customRequests/${o.customRequestId}`) : null;
    const reqSnap = reqRef ? await tx.get(reqRef) : null;

    // escritas
    const update: Record<string, unknown> = {status: target, updatedAt: FieldValue.serverTimestamp()};
    if (tracking) update["shipping.trackingCode"] = tracking;
    tx.update(ref, update);
    addOrderEvent(tx, ref, {from, to: target, actorUid: caller.uid, actorRole: caller.role, note: tracking ? `Rastreio: ${tracking}` : undefined});

    if (reqRef && reqSnap?.exists) {
      const mirror = {shipped: "shipped", ready_for_pickup: "shipped", delivered: "delivered"}[target as string];
      if (mirror && canTransitionRequest(reqSnap.data()?.status as RequestStatus, mirror as RequestStatus)) tx.update(reqRef, {status: mirror, updatedAt: FieldValue.serverTimestamp()});
    }
    restore?.();
    pending?.docs.forEach((p) => tx.update(p.ref, {status: "expired", updatedAt: FieldValue.serverTimestamp()}));
    return (pending?.docs ?? []).map((p) => p.data().providerPaymentId as string | undefined).filter((x): x is string => !!x);
  });

  await cancelProviderPayments(providerIds);
  await audit(caller, "order.status", orderId, {to: target});
  return {ok: true};
});
