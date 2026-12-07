import {HttpsError} from "firebase-functions/v2/https";

export const invalid = (msg: string) => new HttpsError("invalid-argument", msg);
export const precondition = (msg: string) => new HttpsError("failed-precondition", msg);
export const notFound = (msg: string) => new HttpsError("not-found", msg);
export const denied = (msg = "Você não tem permissão para isso.") => new HttpsError("permission-denied", msg);
