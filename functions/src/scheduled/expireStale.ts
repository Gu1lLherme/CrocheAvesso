import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {onSchedule} from "firebase-functions/v2/scheduler";
import * as logger from "firebase-functions/logger";
import {MP_ACCESS_TOKEN} from "../config";
import {db} from "../lib/admin";
import {addOrderEvent, OrderItemDoc, prepareStockRestore} from "../lib/orderOps";
import {cancelProviderPayments} from "../payments/mercadopago";

/** A cada 5 min: expira pedidos sem pagamento (devolvendo estoque) e orçamentos vencidos. */
export const expireStale = onSchedule({schedule: "every 5 minutes", secrets: [MP_ACCESS_TOKEN]}, async () => {
  const now = Timestamp.now();

  const orders = await db.collection("orders")
    .where("status", "==", "pending_payment").where("expiresAt", "<=", now).limit(100).get();
  let expiredOrders = 0;
  for (const doc of orders.docs) {
    const providerIds = await db.runTransaction(async (tx) => {
      const snap = await tx.get(doc.ref);
      const o = snap.data();
      if (!o || o.status !== "pending_payment") return [] as string[];
      const pending = await tx.get(db.collection("payments").where("orderId", "==", doc.id).where("status", "==", "pending"));
      const restore = await prepareStockRestore(tx, o.items as OrderItemDoc[]);
      restore();
      tx.update(doc.ref, {status: "expired", updatedAt: FieldValue.serverTimestamp()});
      addOrderEvent(tx, doc.ref, {from: "pending_payment", to: "expired", actorUid: "system", actorRole: "system", note: "Pagamento não confirmado a tempo"});
      pending.docs.forEach((p) => tx.update(p.ref, {status: "expired", updatedAt: FieldValue.serverTimestamp()}));
      expiredOrders++;
      return pending.docs.map((p) => p.data().providerPaymentId as string | undefined).filter((x): x is string => !!x);
    });
    await cancelProviderPayments(providerIds);
  }

  const quotes = await db.collection("customRequests")
    .where("status", "==", "quoted").where("quote.validUntil", "<=", now).limit(100).get();
  await Promise.all(quotes.docs.map((d) => d.ref.update({status: "expired", updatedAt: FieldValue.serverTimestamp()})));

  logger.info("expireStale done", {orders: expiredOrders, quotes: quotes.size});
});
