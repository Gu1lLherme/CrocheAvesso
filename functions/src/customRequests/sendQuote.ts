import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import {db} from "../lib/admin";
import {audit} from "../lib/audit";
import {notFound, precondition} from "../lib/errors";
import {requireStaff} from "../lib/guards";
import {asObject, int, str} from "../lib/validate";
import {RequestStatus} from "../domain/requestStatus";

/** Equipe envia (ou revisa) o orçamento. A encomenda vai para "quoted". */
export const sendQuote = onCall(async (req) => {
  const caller = requireStaff(req);
  const d = asObject(req.data);
  const requestId = str(d.requestId, "requestId", {max: 128});
  const amountCents = int(d.amountCents, "valor", 100, 10_000_000);
  const depositPercent = int(d.depositPercent, "sinal", 10, 100);
  const estimatedDays = int(d.estimatedDays, "prazo", 1, 365);
  const validityDays = int(d.validityDays, "validade", 1, 60);
  const notes = str(d.notes, "observações", {optional: true, max: 1000});

  const ref = db.doc(`customRequests/${requestId}`);
  const settings = (await db.doc("settings/public").get()).data();

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const r = snap.data();
    if (!snap.exists || !r) throw notFound("Encomenda não encontrada.");
    const status = r.status as RequestStatus;
    if (!["new", "in_review", "quoted"].includes(status)) {
      throw precondition("Esta encomenda não aceita orçamento no estado atual.");
    }
    tx.update(ref, {
      status: "quoted",
      assignedTo: caller.uid,
      quote: {
        amountCents, depositPercent, estimatedDays, notes: notes || null,
        validUntil: Timestamp.fromMillis(Date.now() + validityDays * 86_400_000),
        termsVersion: (settings?.termsVersion as string | undefined) ?? null,
        quotedBy: caller.uid,
        quotedAt: FieldValue.serverTimestamp(),
      },
      updatedAt: FieldValue.serverTimestamp(),
    });
  });

  await audit(caller, "request.quote", requestId, {amountCents, depositPercent});
  return {ok: true};
});
