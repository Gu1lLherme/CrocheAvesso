import * as logger from "firebase-functions/logger";
import {HttpsError} from "firebase-functions/v2/https";
import {MP_ACCESS_TOKEN, PLACEHOLDER_SECRET} from "../config";
import {centsToReais} from "../domain/money";

const API = "https://api.mercadopago.com";

export interface MpPayment {
  id: number;
  status: string; // approved | pending | in_process | rejected | cancelled | refunded | charged_back
  status_detail?: string;
  external_reference?: string;
  transaction_amount: number;
  date_of_expiration?: string | null;
  point_of_interaction?: {transaction_data?: {qr_code?: string; qr_code_base64?: string; ticket_url?: string}};
}

function token(): string {
  const t = MP_ACCESS_TOKEN.value();
  if (!t || t === PLACEHOLDER_SECRET) {
    throw new HttpsError("failed-precondition", "Pagamentos ainda não configurados. Fale com a loja.");
  }
  return t;
}

async function call<T>(method: string, path: string, body?: unknown, idempotencyKey?: string): Promise<T> {
  const res = await fetch(`${API}${path}`, {
    method,
    headers: {
      "Authorization": `Bearer ${token()}`,
      "Content-Type": "application/json",
      ...(idempotencyKey ? {"X-Idempotency-Key": idempotencyKey} : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(15_000),
  });
  if (!res.ok) {
    const text = await res.text().catch(() => "");
    logger.error("mercadopago error", {method, path, status: res.status, body: text.slice(0, 500)});
    throw new HttpsError("unavailable", "Não foi possível falar com o Mercado Pago. Tente novamente.");
  }
  return (await res.json()) as T;
}

/** Data no formato exigido pelo MP: yyyy-MM-ddTHH:mm:ss.SSS-03:00 (horário de Brasília, sem horário de verão). */
export function toMpDate(d: Date): string {
  const br = new Date(d.getTime() - 3 * 3600_000);
  return br.toISOString().replace("Z", "-03:00");
}

export interface CreatePixInput {
  paymentId: string; // id do nosso documento em payments/ (external_reference e chave de idempotência)
  amountCents: number;
  description: string;
  email: string;
  firstName: string;
  lastName: string;
  cpf?: string;
  expiresAt: Date;
  notificationUrl: string;
}

export function createPix(input: CreatePixInput): Promise<MpPayment> {
  return call<MpPayment>("POST", "/v1/payments", {
    transaction_amount: centsToReais(input.amountCents),
    description: input.description,
    payment_method_id: "pix",
    external_reference: input.paymentId,
    date_of_expiration: toMpDate(input.expiresAt),
    notification_url: input.notificationUrl,
    payer: {
      email: input.email,
      first_name: input.firstName,
      last_name: input.lastName,
      ...(input.cpf ? {identification: {type: "CPF", number: input.cpf}} : {}),
    },
  }, input.paymentId);
}

export const getPayment = (id: string | number) => call<MpPayment>("GET", `/v1/payments/${encodeURIComponent(String(id))}`);

/** Cancela pagamentos pendentes no MP (melhor esforço: erros só vão para o log). */
export async function cancelProviderPayments(ids: string[]): Promise<void> {
  await Promise.all(ids.map(async (id) => {
    try {
      await call("PUT", `/v1/payments/${encodeURIComponent(id)}`, {status: "cancelled"});
    } catch (e) {
      logger.warn("could not cancel provider payment", {id, error: String(e)});
    }
  }));
}

/** Estado do MP → estado interno de payments/. */
export function mapStatus(mp: string): "pending" | "approved" | "rejected" | "refunded" | "expired" {
  switch (mp) {
    case "approved": return "approved";
    case "refunded":
    case "charged_back": return "refunded";
    case "rejected": return "rejected";
    case "cancelled": return "expired";
    default: return "pending"; // pending, in_process, authorized...
  }
}
