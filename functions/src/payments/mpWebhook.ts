import {onRequest} from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import {MP_ACCESS_TOKEN, MP_WEBHOOK_SECRET, PLACEHOLDER_SECRET} from "../config";
import {applyMpPayment} from "./applyPayment";
import {getPayment} from "./mercadopago";
import {verifyMpSignature} from "./signature";

/**
 * Webhook do Mercado Pago. Não confia no corpo: valida a assinatura e CONSULTA o pagamento
 * na API antes de alterar qualquer coisa. Responde 200 para tudo que não for retentável.
 */
export const mpWebhook = onRequest({secrets: [MP_ACCESS_TOKEN, MP_WEBHOOK_SECRET]}, async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).send("method not allowed");
    return;
  }

  const body = (req.body ?? {}) as {type?: string; data?: {id?: string | number}};
  const dataId = String(req.query["data.id"] ?? body.data?.id ?? "");
  const type = String(req.query["type"] ?? req.query["topic"] ?? body.type ?? "");

  const emulator = process.env.FUNCTIONS_EMULATOR === "true";
  if (!emulator) {
    const secret = MP_WEBHOOK_SECRET.value();
    if (!secret || secret === PLACEHOLDER_SECRET) {
      res.status(503).send("webhook not configured");
      return;
    }
    const ok = verifyMpSignature({
      secret,
      signatureHeader: req.header("x-signature"),
      requestId: req.header("x-request-id"),
      dataId,
    });
    if (!ok) {
      logger.warn("invalid mp signature", {dataId});
      res.status(401).send("invalid signature");
      return;
    }
  }

  if (type !== "payment" || !dataId) {
    res.status(200).send("ignored");
    return;
  }

  try {
    const mp = await getPayment(dataId);
    const changed = await applyMpPayment(mp);
    logger.info("mp webhook processed", {dataId, status: mp.status, changed});
    res.status(200).send("ok");
  } catch (e) {
    logger.error("mp webhook failed", {dataId, error: String(e)});
    res.status(500).send("error"); // o MP tenta de novo
  }
});
