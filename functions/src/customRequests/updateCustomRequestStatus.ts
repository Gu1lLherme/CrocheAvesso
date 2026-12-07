import {FieldValue} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import {db} from "../lib/admin";
import {audit} from "../lib/audit";
import {notFound, precondition} from "../lib/errors";
import {requireStaff} from "../lib/guards";
import {addOrderEvent} from "../lib/orderOps";
import {asObject, oneOf, str} from "../lib/validate";
import {canTransitionRequest, RequestStatus, STAFF_SETTABLE_REQUEST} from "../domain/requestStatus";

/** Equipe move a encomenda entre etapas simples (análise, recusa, cancelamento, pronta). */
export const updateCustomRequestStatus = onCall(async (req) => {
  const caller = requireStaff(req);
  const d = asObject(req.data);
  const requestId = str(d.requestId, "requestId", {max: 128});
  const target = oneOf(d.status, "status", STAFF_SETTABLE_REQUEST) as RequestStatus;

  const ref = db.doc(`customRequests/${requestId}`);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const r = snap.data();
    if (!snap.exists || !r) throw notFound("Encomenda não encontrada.");
    const from = r.status as RequestStatus;
    if (!canTransitionRequest(from, target)) throw precondition(`Não é possível ir de "${from}" para "${target}".`);

    const orderRef = r.orderId ? db.doc(`orders/${r.orderId}`) : null;
    const order = orderRef ? (await tx.get(orderRef)).data() : undefined;

    if (target === "cancelled" && order) {
      if ((order.paidCents as number) > 0) {
        throw precondition("Já há pagamento nesta encomenda. Reembolse no Mercado Pago antes de cancelar.");
      }
      if (order.status === "pending_payment") {
        tx.update(orderRef!, {status: "cancelled", updatedAt: FieldValue.serverTimestamp()});
        addOrderEvent(tx, orderRef!, {from: "pending_payment", to: "cancelled", actorUid: caller.uid, actorRole: caller.role, note: "Encomenda cancelada"});
      }
    }
    tx.update(ref, {status: target, assignedTo: caller.uid, updatedAt: FieldValue.serverTimestamp()});
  });

  await audit(caller, "request.status", requestId, {to: target});
  return {ok: true};
});
