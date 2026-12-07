import {auth, db} from "../lib/admin";

const PROJECT = process.env.GCLOUD_PROJECT ?? "crocheavesso";
const AUTH_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST ?? "127.0.0.1:9099";
const FN_BASE = `http://127.0.0.1:5001/${PROJECT}/southamerica-east1`;

export interface TestUser {uid: string; email: string; token: string}

async function signIn(email: string, password: string): Promise<{idToken: string; localId: string}> {
  const res = await fetch(`http://${AUTH_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake`, {
    method: "POST", headers: {"Content-Type": "application/json"},
    body: JSON.stringify({email, password, returnSecureToken: true}),
  });
  return (await res.json()) as {idToken: string; localId: string};
}

/** Cria usuário no emulador; o papel vai como custom claim (token obtido depois de definir). */
export async function createUser(name: string, role: "customer" | "staff" | "admin" = "customer"): Promise<TestUser> {
  const email = `${name}-${Date.now()}-${Math.floor(Math.random() * 1e6)}@teste.com`;
  const user = await auth.createUser({email, password: "123456", displayName: name});
  if (role !== "customer") await auth.setCustomUserClaims(user.uid, {role});
  await db.doc(`users/${user.uid}`).set({displayName: name, email, role});
  const {idToken} = await signIn(email, "123456");
  return {uid: user.uid, email, token: idToken};
}

export interface CallResult {ok: boolean; data?: any; code?: string; message?: string}

/** Chama uma função callable pelo protocolo HTTP (como o SDK do app faz). */
export async function call(name: string, data: unknown, user?: TestUser): Promise<CallResult> {
  const res = await fetch(`${FN_BASE}/${name}`, {
    method: "POST",
    headers: {"Content-Type": "application/json", ...(user ? {Authorization: `Bearer ${user.token}`} : {})},
    body: JSON.stringify({data}),
  });
  const json: any = await res.json();
  if (json.error) return {ok: false, code: json.error.status, message: json.error.message};
  return {ok: true, data: json.result};
}

export async function seedCatalog(opts: {stock?: number} = {}): Promise<string> {
  await db.doc("settings/public").set({
    pickup: {enabled: true, address: "Ateliê"},
    shippingRates: [
      {id: "se", label: "Sergipe", regionUF: ["SE"], priceCents: 1500, estimatedDays: 4},
      {id: "br", label: "Brasil", regionUF: [], priceCents: 2900, estimatedDays: 9},
    ],
    freeShippingOverCents: 50000,
    termsVersion: "2026-12",
  });
  const ref = db.collection("products").doc();
  await ref.set({
    name: "Cesto teste", slug: `cesto-${ref.id}`, priceCents: 8900, stock: opts.stock ?? 3, trackStock: true,
    active: true, images: [], categoryId: "", createdAt: new Date(),
  });
  return ref.id;
}

export const CPF = "52998224725";
export const ADDRESS = {recipient: "Ana", zip: "49000000", street: "Rua A", number: "10", district: "Centro", city: "Aracaju", state: "SE"};
export const PAYER = {name: "Ana Silva", phone: "79999990000", cpf: CPF};
