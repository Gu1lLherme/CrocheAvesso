import {FieldValue} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import {db} from "../lib/admin";
import {denied, notFound, precondition} from "../lib/errors";
import {requireCaller} from "../lib/guards";
import {addOrderEvent, OrderItemDoc, prepareStockRestore} from "../lib/orderOps";
import {asObject, str} from "../lib/validate";
import {cancelProviderPayments} from "../payments/mercadopago";

/** Cliente cancela o próprio pedido enquanto aguarda pagamento. Devolve o estoque. */
export const cancelOrder = onCall({secrets: ["MP_ACCESS_TOKEN"]}, async (req) => {
  const caller = requireCaller(req);
  const orderId = str(asObject(req.data).orderId, "orderId", {max: 128});
  const ref = db.doc(`orders/${orderId}`);

  const pendingProviderIds = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const o = snap.data();
    if (!snap.exists || !o) throw notFound("Pedido não encontrado.");
    if (o.userId !== caller.uid) throw denied();
    if (o.status !== "pending_payment") throw precondition("Só é possível cancelar pedidos aguardando pagamento.");

    const payments = await tx.get(db.collection("payments").where("orderId", "==", orderId).where("status", "==", "pending"));
    const apply = await prepareStockRestore(tx, o.items as OrderItemDoc[]);

    apply();
    tx.update(ref, {status: "cancelled", updatedAt: FieldValue.serverTimestamp()});
    addOrderEvent(tx, ref, {from: "pending_payment", to: "cancelled", actorUid: caller.uid, actorRole: caller.role, note: "Cancelado pelo cliente"});
    payments.docs.forEach((p) => tx.update(p.ref, {status: "expired", updatedAt: FieldValue.serverTimestamp()}));
    return payments.docs.map((p) => p.data().providerPaymentId as string | undefined).filter((x): x is string => !!x);
  });

  await cancelProviderPayments(pendingProviderIds); // melhor esforço
  return {ok: true};
});
