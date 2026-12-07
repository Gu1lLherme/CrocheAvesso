import {createHmac, timingSafeEqual} from "node:crypto";

/**
 * Valida a assinatura `x-signature` do webhook do Mercado Pago.
 * Cabeçalho: "ts=<timestamp>,v1=<hmac>". Manifesto: "id:<data.id>;request-id:<x-request-id>;ts:<ts>;".
 */
export function verifyMpSignature(opts: {
  secret: string;
  signatureHeader: string | undefined;
  requestId: string | undefined;
  dataId: string | undefined;
}): boolean {
  const {secret, signatureHeader, requestId, dataId} = opts;
  if (!signatureHeader || !dataId) return false;

  const parts = Object.fromEntries(
    signatureHeader.split(",").map((kv) => {
      const i = kv.indexOf("=");
      return [kv.slice(0, i).trim(), kv.slice(i + 1).trim()];
    })
  );
  const ts = parts["ts"];
  const v1 = parts["v1"];
  if (!ts || !v1) return false;

  // IDs alfanuméricos devem ir em minúsculas no manifesto.
  const id = /^[a-z0-9]+$/i.test(dataId) ? dataId.toLowerCase() : dataId;
  let manifest = `id:${id};`;
  if (requestId) manifest += `request-id:${requestId};`;
  manifest += `ts:${ts};`;

  const expected = createHmac("sha256", secret).update(manifest).digest("hex");
  const a = Buffer.from(expected);
  const b = Buffer.from(v1);
  return a.length === b.length && timingSafeEqual(a, b);
}
