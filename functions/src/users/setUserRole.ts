import {FieldValue} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import {auth, db} from "../lib/admin";
import {audit} from "../lib/audit";
import {notFound, precondition} from "../lib/errors";
import {requireRole} from "../lib/guards";
import {asObject, oneOf, str} from "../lib/validate";

/** Admin define o papel de um usuário (custom claim + espelho em users/). Nunca rebaixa o último admin. */
export const setUserRole = onCall(async (req) => {
  const caller = requireRole(req, "admin");
  const d = asObject(req.data);
  const role = oneOf(d.role, "role", ["customer", "staff", "admin"] as const);
  const target = d.uid ? str(d.uid, "uid", {max: 128}) : (await auth.getUserByEmail(str(d.email, "email", {max: 200})).catch(() => null))?.uid;
  if (!target) throw notFound("Usuário não encontrado.");

  const current = (await auth.getUser(target)).customClaims?.["role"];
  if (current === "admin" && role !== "admin") {
    const admins = await db.collection("users").where("role", "==", "admin").limit(2).get();
    if (admins.size < 2) throw precondition("Deve existir pelo menos um administrador.");
  }

  await auth.setCustomUserClaims(target, {role});
  await db.doc(`users/${target}`).set({role, updatedAt: FieldValue.serverTimestamp()}, {merge: true});
  await audit(caller, "user.role", target, {role});
  return {ok: true};
});
