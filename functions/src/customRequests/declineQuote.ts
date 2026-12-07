import {FieldValue} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import {db} from "../lib/admin";
import {denied, notFound, precondition} from "../lib/errors";
import {requireCaller} from "../lib/guards";
import {asObject, str} from "../lib/validate";

/** Cliente recusa o orçamento. */
export const declineQuote = onCall(async (req) => {
  const caller = requireCaller(req);
  const requestId = str(asObject(req.data).requestId, "requestId", {max: 128});
  const ref = db.doc(`customRequests/${requestId}`);

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const r = snap.data();
    if (!snap.exists || !r) throw notFound("Encomenda não encontrada.");
    if (r.userId !== caller.uid) throw denied();
    if (r.status !== "quoted") throw precondition("Não há orçamento aberto nesta encomenda.");
    tx.update(ref, {status: "declined_by_customer", updatedAt: FieldValue.serverTimestamp()});
  });
  return {ok: true};
});
