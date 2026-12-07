import {CallableRequest, HttpsError} from "firebase-functions/v2/https";
import {denied} from "./errors";

export type Role = "customer" | "staff" | "admin";

export interface Caller {
  uid: string;
  email: string;
  role: Role;
}

/** Exige login e devolve uid/e-mail/papel (custom claim `role`, padrão customer). */
export function requireCaller(req: CallableRequest<unknown>): Caller {
  if (!req.auth) throw new HttpsError("unauthenticated", "Entre na sua conta para continuar.");
  const claim = req.auth.token["role"];
  const role: Role = claim === "admin" || claim === "staff" ? claim : "customer";
  return {uid: req.auth.uid, email: (req.auth.token.email as string | undefined) ?? "", role};
}

export function requireRole(req: CallableRequest<unknown>, ...roles: Role[]): Caller {
  const caller = requireCaller(req);
  if (!roles.includes(caller.role)) throw denied();
  return caller;
}

/** Equipe (atendente ou admin). */
export const requireStaff = (req: CallableRequest<unknown>) => requireRole(req, "staff", "admin");
