import {FieldValue, Firestore} from "firebase-admin/firestore";
import {db} from "./admin";
import type {Caller} from "./guards";

/** Registro de ações administrativas (coleção auditLogs, só leitura para admin). */
export async function audit(
  actor: Caller,
  action: string,
  target: string,
  meta: Record<string, unknown> = {},
  firestore: Firestore = db
): Promise<void> {
  await firestore.collection("auditLogs").add({
    actorUid: actor.uid,
    actorRole: actor.role,
    action,
    target,
    meta,
    at: FieldValue.serverTimestamp(),
  });
}
