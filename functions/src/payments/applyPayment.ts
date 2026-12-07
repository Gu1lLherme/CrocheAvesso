import {FieldValue} from "firebase-admin/firestore";
import * as logger from "firebase-functions/logger";
import {db} from "../lib/admin";
import {addOrderEvent} from "../lib/orderOps";
import {canTransition, isDead, OrderStatus} from "../domain/orderStatus";
import {canTransitionRequest, RequestStatus} from "../domain/requestStatus";
import {mapStatus, MpPayment} from "./mercadopago";

const SYSTEM = {actorUid: "system", actorRole: "system"};

/**
 * Aplica o estado de um pagamento do Mercado Pago ao nosso modelo. Idempotente:
 * receber a mesma notificação várias vezes não soma o valor duas vezes.
 * Retorna true se algo mudou.
 */
export async function applyMpPayment(mp: MpPayment): Promise<boolean> {
  const paymentId = mp.external_reference;
  if (!paymentId) {
    logger.warn("mp payment without external_reference", {id: mp.id});
    return false;
  }
  const payRef = db.doc(`payments/${paymentId}`);
  const next = mapStatus(mp.status);

  return db.runTransaction(async (tx) => {
    const paySnap = await tx.get(payRef);
    const pay = paySnap.data();
    if (!paySnap.exists || !pay) {
      logger.warn("payment doc not found", {paymentId, mpId: mp.id});
      return false;
    }
    if (pay.providerPaymentId && pay.providerPaymentId !== String(mp.id)) {
      logger.error("provider id mismatch", {paymentId, expected: pay.providerPaymentId, got: mp.id});
      return false;
    }
    const current = pay.status as string;
    if (current === next) return false;
    if (current === "refunded") return false;
    if (current === "approved" && next !== "refunded") return false;

    const orderRef = db.doc(`orders/${pay.orderId}`);
    const orderSnap = await tx.get(orderRef);
    const order = orderSnap.data();
    const reqRef = order?.customRequestId ? db.doc(`customRequests/${order.customRequestId}`) : null;
    const reqSnap = reqRef ? await tx.get(reqRef) : null;

    if (next === "approved" && Math.round(mp.transaction_amount * 100) !== pay.amountCents) {
      logger.error("amount mismatch", {paymentId, expected: pay.amountCents, got: mp.transaction_amount});
      return false;
    }

    tx.update(payRef, {status: next, statusDetail: mp.status_detail ?? null, updatedAt: FieldValue.serverTimestamp()});
    if (!orderSnap.exists || !order) return true;

    const status = order.status as OrderStatus;
    const paidNow = (order.paidCents as number) ?? 0;

    if (next === "approved") {
      tx.update(orderRef, {paidCents: FieldValue.increment(pay.amountCents), updatedAt: FieldValue.serverTimestamp()});
      if (isDead(status)) {
        tx.update(orderRef, {refundRequired: true});
        addOrderEvent(tx, orderRef, {...SYSTEM, from: status, to: status, note: "Pagamento aprovado após cancelamento/expiração: reembolsar no Mercado Pago."});
      } else if (status === "pending_payment") {
        tx.update(orderRef, {status: "paid", expiresAt: null});
        addOrderEvent(tx, orderRef, {...SYSTEM, from: status, to: "paid", note: `Pagamento ${pay.kind} aprovado`});
      } else {
        addOrderEvent(tx, orderRef, {...SYSTEM, from: status, to: status, note: `Pagamento ${pay.kind} aprovado`});
      }
      const reqStatus = reqSnap?.data()?.status as RequestStatus | undefined;
      if (reqRef && pay.kind === "deposit" && reqStatus && canTransitionRequest(reqStatus, "in_production")) {
        tx.update(reqRef, {status: "in_production", updatedAt: FieldValue.serverTimestamp()});
      }
    } else if (next === "refunded") {
      const remaining = Math.max(0, paidNow - pay.amountCents);
      tx.update(orderRef, {paidCents: remaining, updatedAt: FieldValue.serverTimestamp()});
      if (remaining === 0 && canTransition(status, "refunded")) {
        tx.update(orderRef, {status: "refunded"});
        addOrderEvent(tx, orderRef, {...SYSTEM, from: status, to: "refunded", note: "Reembolso confirmado pelo Mercado Pago"});
      } else {
        addOrderEvent(tx, orderRef, {...SYSTEM, from: status, to: status, note: "Reembolso registrado; revisar o pedido manualmente."});
      }
    }
    return true;
  });
}
