import assert from "node:assert/strict";
import {createHmac} from "node:crypto";
import {describe, it} from "node:test";
import {isValidCpf} from "../lib/validate";
import {mapStatus, toMpDate} from "../payments/mercadopago";
import {verifyMpSignature} from "../payments/signature";
import {canTransition} from "./orderStatus";
import {percentOf} from "./money";
import {canTransitionRequest} from "./requestStatus";
import {quoteShipping} from "./shipping";

const settings = {
  shippingRates: [
    {label: "SE", regionUF: ["SE"], priceCents: 1500, estimatedDays: 4},
    {label: "Brasil", regionUF: [], priceCents: 2900, estimatedDays: 9},
  ],
  freeShippingOverCents: 25000,
};

describe("frete", () => {
  it("primeira faixa que casa vence", () => {
    assert.deepEqual(quoteShipping(settings, "se", 10000), {label: "SE", priceCents: 1500, days: 4});
    assert.equal(quoteShipping(settings, "BA", 10000)?.priceCents, 2900);
  });
  it("frete grátis acima do mínimo", () => {
    assert.equal(quoteShipping(settings, "SE", 25000)?.priceCents, 0);
  });
  it("sem faixas não entrega", () => {
    assert.equal(quoteShipping({}, "SE", 100), null);
  });
});

describe("máquinas de estado", () => {
  it("pedido", () => {
    assert.ok(canTransition("pending_payment", "paid"));
    assert.ok(!canTransition("pending_payment", "shipped"));
    assert.ok(!canTransition("cancelled", "paid"));
  });
  it("encomenda", () => {
    assert.ok(canTransitionRequest("in_review", "quoted"));
    assert.ok(!canTransitionRequest("new", "quoted"));
    assert.ok(canTransitionRequest("accepted", "in_production"));
  });
});

describe("assinatura do webhook", () => {
  const secret = "segredo";
  const sign = (id: string, reqId: string, ts: string) =>
    createHmac("sha256", secret).update(`id:${id};request-id:${reqId};ts:${ts};`).digest("hex");

  it("aceita assinatura válida e rejeita adulterada", () => {
    const v1 = sign("abc123", "req-1", "1700000000");
    const header = `ts=1700000000,v1=${v1}`;
    assert.ok(verifyMpSignature({secret, signatureHeader: header, requestId: "req-1", dataId: "ABC123"}));
    assert.ok(!verifyMpSignature({secret, signatureHeader: header, requestId: "req-2", dataId: "abc123"}));
    assert.ok(!verifyMpSignature({secret: "outro", signatureHeader: header, requestId: "req-1", dataId: "abc123"}));
    assert.ok(!verifyMpSignature({secret, signatureHeader: undefined, requestId: "req-1", dataId: "abc123"}));
  });
});

describe("utilitários", () => {
  it("CPF", () => {
    assert.ok(isValidCpf("529.982.247-25"));
    assert.ok(!isValidCpf("111.111.111-11"));
  });
  it("percentual em centavos arredonda para baixo", () => {
    assert.equal(percentOf(10001, 50), 5000);
    assert.equal(percentOf(20000, 30), 6000);
  });
  it("data do MP em horário de Brasília", () => {
    assert.equal(toMpDate(new Date("2026-12-07T15:00:00.000Z")), "2026-12-07T12:00:00.000-03:00");
  });
  it("status do MP", () => {
    assert.equal(mapStatus("approved"), "approved");
    assert.equal(mapStatus("in_process"), "pending");
    assert.equal(mapStatus("cancelled"), "expired");
    assert.equal(mapStatus("charged_back"), "refunded");
  });
});
