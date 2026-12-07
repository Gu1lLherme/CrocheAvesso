import {getApp, getApps, initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore} from "firebase-admin/firestore";

if (getApps().length === 0) initializeApp();

/** Banco do Firestore do projeto (não é o `(default)`). Igual a firebase.json e ao app Flutter. */
export const FIRESTORE_DATABASE_ID = "avessodata";

export const db = getFirestore(getApp(), FIRESTORE_DATABASE_ID);
// Campos opcionais ausentes (undefined) são omitidos em vez de rejeitar a escrita.
db.settings({ignoreUndefinedProperties: true});
export const auth = getAuth();
