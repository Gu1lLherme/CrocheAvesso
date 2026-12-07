import assert from "node:assert/strict";
import {before, describe, it} from "node:test";
import {db} from "../lib/admin";
import {applyMpPayment} from "../payments/applyPayment";
import type {MpPayment} from "../payments/mercadopago";
import {ADDRESS, call, createUser, PAYER, seedCatalog, TestUser} from "./helpers";

const stockOf = async (id: string) => (await db.doc(`products/${id}`).get()).data()!.stock as number;
const orderOf = async (id: string) => (await db.doc(`orders/${id}`).get()).data()!;

describe("pedido de estoque", () => {
  let customer: TestUser;
  let productId: string;

  before(async () => {
    customer = await createUser("cliente");
    productId = await seedCatalog({stock: 3});
  });

  it("exige login", async () => {
    const r = await call("createOrder", {});
    assert.equal(r.code, "UNAUTHENTICATED");
  });

  it("calcula preço e frete no servidor, reserva estoque e numera o pedido", async () => {
    const r = await call("createOrder", {
      items: [{productId, qty: 2}], shippingMethod: "delivery", address: ADDRESS, payer: PAYER,
    }, customer);
    assert.ok(r.ok, r.message);
    assert.equal(r.data.totalCents, 2 * 8900 + 1500);
    assert.equal(r.data.number, 1001);
    assert.equal(await stockOf(productId), 1);

    const o = await orderOf(r.data.orderId);
    assert.equal(o.status, "pending_payment");
    assert.equal(o.userId, customer.uid);
    assert.equal(o.items[0].unitCents, 8900);
    assert.equal(o.payerSnapshot.cpf, undefined, "CPF não vai para o pedido");
    const profile = (await db.doc(`users/${customer.uid}/private/profile`).get()).data();
    assert.equal(profile?.cpf, "52998224725");
    const events = await db.collection(`orders/${r.data.orderId}/events`).get();
    assert.equal(events.size, 1);
  });

  it("recusa estoque insuficiente, CPF inválido e região sem entrega", async () => {
    const tooMany = await call("createOrder", {items: [{productId, qty: 5}], shippingMethod: "pickup", payer: PAYER}, customer);
    assert.equal(tooMany.code, "FAILED_PRECONDITION");
    const badCpf = await call("createOrder", {items: [{productId, qty: 1}], shippingMethod: "pickup", payer: {...PAYER, cpf: "11111111111"}}, customer);
    assert.equal(badCpf.code, "INVALID_ARGUMENT");
    assert.equal(await stockOf(productId), 1, "falhas não alteram estoque");
  });

  it("cancelar devolve o estoque; só o dono cancela", async () => {
    const created = await call("createOrder", {items: [{productId, qty: 1}], shippingMethod: "pickup", payer: PAYER}, customer);
    assert.ok(created.ok, created.message);
    assert.equal(await stockOf(productId), 0);

    const other = await createUser("outra");
    assert.equal((await call("cancelOrder", {orderId: created.data.orderId}, other)).code, "PERMISSION_DENIED");

    const r = await call("cancelOrder", {orderId: created.data.orderId}, customer);
    assert.ok(r.ok, r.message);
    assert.equal(await stockOf(productId), 1);
    assert.equal((await orderOf(created.data.orderId)).status, "cancelled");
  });

  it("pagamento aprovado é idempotente e confere o valor", async () => {
    const created = await call("createOrder", {items: [{productId, qty: 1}], shippingMethod: "pickup", payer: PAYER}, customer);
    const orderId = created.data.orderId as string;
    const payRef = db.collection("payments").doc();
    await payRef.set({orderId, userId: customer.uid, kind: "full", status: "pending", amountCents: 8900, providerPaymentId: "777"});
    const mp = (status: string, amount = 89): MpPayment => ({id: 777, status, external_reference: payRef.id, transaction_amount: amount});

    assert.equal(await applyMpPayment(mp("approved", 10)), false, "valor divergente é ignorado");
    assert.equal((await orderOf(orderId)).status, "pending_payment");

    assert.equal(await applyMpPayment(mp("approved")), true);
    assert.equal(await applyMpPayment(mp("approved")), false, "segunda notificação não faz nada");
    const o = await orderOf(orderId);
    assert.equal(o.status, "paid");
    assert.equal(o.paidCents, 8900);

    assert.equal(await applyMpPayment(mp("refunded")), true);
    const after = await orderOf(orderId);
    assert.equal(after.status, "refunded");
    assert.equal(after.paidCents, 0);
  });

  it("createPayment sem credenciais do Mercado Pago falha com mensagem clara", async () => {
    await db.doc(`products/${productId}`).update({stock: 5});
    const created = await call("createOrder", {items: [{productId, qty: 1}], shippingMethod: "pickup", payer: PAYER}, customer);
    assert.ok(created.ok, created.message);
    const r = await call("createPayment", {orderId: created.data.orderId, method: "pix"}, customer);
    assert.equal(r.code, "FAILED_PRECONDITION");
    assert.match(r.message ?? "", /Pagamentos ainda não configurados/);
    const leftovers = await db.collection("payments").where("orderId", "==", created.data.orderId).get();
    assert.equal(leftovers.size, 0, "não deixa pagamento órfão");
  });
});

describe("status do pedido pela equipe", () => {
  it("cliente não pode; equipe segue a máquina de estados e exige saldo pago para enviar", async () => {
    const customer = await createUser("c2");
    const staff = await createUser("atendente", "staff");
    const productId = await seedCatalog({stock: 5});
    const created = await call("createOrder", {items: [{productId, qty: 1}], shippingMethod: "delivery", address: ADDRESS, payer: PAYER}, customer);
    const orderId = created.data.orderId as string;

    assert.equal((await call("updateOrderStatus", {orderId, status: "preparing"}, customer)).code, "PERMISSION_DENIED");
    assert.equal((await call("updateOrderStatus", {orderId, status: "preparing"}, staff)).code, "FAILED_PRECONDITION", "ainda não pago");
    assert.equal((await call("updateOrderStatus", {orderId, status: "paid"}, staff)).code, "INVALID_ARGUMENT", "paid só pelo webhook");

    await db.doc(`orders/${orderId}`).update({status: "paid", paidCents: 8900 + 1500});
    assert.ok((await call("updateOrderStatus", {orderId, status: "preparing"}, staff)).ok);
    const shipped = await call("updateOrderStatus", {orderId, status: "shipped", trackingCode: "BR123"}, staff);
    assert.ok(shipped.ok, shipped.message);
    const o = await orderOf(orderId);
    assert.equal(o.status, "shipped");
    assert.equal(o.shipping.trackingCode, "BR123");
    assert.equal((await call("updateOrderStatus", {orderId, status: "ready_for_pickup"}, staff)).code, "FAILED_PRECONDITION");
  });
});

describe("encomenda personalizada", () => {
  it("orçamento → aceite → sinal → produção, com saldo antes do envio", async () => {
    const customer = await createUser("c3");
    const staff = await createUser("atendente2", "staff");
    await seedCatalog();

    const reqRef = db.collection("customRequests").doc();
    await reqRef.set({
      userId: customer.uid, status: "new", contact: {name: "Ana", email: customer.email},
      spec: {pieceType: "Tapete", description: "Tapete mandala"}, createdAt: new Date(),
    });
    const id = reqRef.id;

    assert.equal((await call("sendQuote", {requestId: id, amountCents: 20000, depositPercent: 50, estimatedDays: 15, validityDays: 7}, customer)).code, "PERMISSION_DENIED");
    const quoted = await call("sendQuote", {requestId: id, amountCents: 20000, depositPercent: 50, estimatedDays: 15, validityDays: 7}, staff);
    assert.ok(quoted.ok, quoted.message);
    assert.equal((await reqRef.get()).data()!.status, "quoted");

    assert.equal((await call("acceptQuote", {requestId: id, termsVersion: "antiga"}, customer)).code, "FAILED_PRECONDITION");
    const accepted = await call("acceptQuote", {requestId: id, termsVersion: "2026-12"}, customer);
    assert.ok(accepted.ok, accepted.message);
    assert.equal(accepted.data.depositCents, 10000);

    const orderId = accepted.data.orderId as string;
    let order = await orderOf(orderId);
    assert.equal(order.type, "custom");
    assert.equal(order.totalCents, 20000);
    assert.equal(order.expiresAt, null);
    assert.equal((await reqRef.get()).data()!.status, "accepted");

    // sinal aprovado pelo Mercado Pago
    const dep = db.collection("payments").doc();
    await dep.set({orderId, userId: customer.uid, kind: "deposit", status: "pending", amountCents: 10000, providerPaymentId: "900"});
    await applyMpPayment({id: 900, status: "approved", external_reference: dep.id, transaction_amount: 100});
    assert.equal((await reqRef.get()).data()!.status, "in_production");
    order = await orderOf(orderId);
    assert.equal(order.status, "paid");
    assert.equal(order.paidCents, 10000);

    // pronta → equipe tenta enviar sem o saldo → bloqueado
    assert.ok((await call("updateCustomRequestStatus", {requestId: id, status: "ready"}, staff)).ok);
    assert.ok((await call("updateOrderStatus", {orderId, status: "preparing"}, staff)).ok);
    assert.equal((await call("updateOrderStatus", {orderId, status: "shipped"}, staff)).code, "FAILED_PRECONDITION");

    // saldo pago → envio libera e espelha na encomenda
    const bal = db.collection("payments").doc();
    await bal.set({orderId, userId: customer.uid, kind: "balance", status: "pending", amountCents: 10000, providerPaymentId: "901"});
    await applyMpPayment({id: 901, status: "approved", external_reference: bal.id, transaction_amount: 100});
    assert.equal((await orderOf(orderId)).paidCents, 20000);
    assert.ok((await call("updateOrderStatus", {orderId, status: "shipped", trackingCode: "BR9"}, staff)).ok);
    assert.equal((await reqRef.get()).data()!.status, "shipped");
  });

  it("recusar orçamento e orçamento vencido", async () => {
    const customer = await createUser("c4");
    const staff = await createUser("atendente3", "staff");
    await seedCatalog();
    const mk = async () => {
      const r = db.collection("customRequests").doc();
      await r.set({userId: customer.uid, status: "in_review", contact: {name: "Ana", email: customer.email}, spec: {pieceType: "Cesto"}, createdAt: new Date()});
      await call("sendQuote", {requestId: r.id, amountCents: 5000, depositPercent: 50, estimatedDays: 5, validityDays: 1}, staff);
      return r;
    };
    const a = await mk();
    assert.ok((await call("declineQuote", {requestId: a.id}, customer)).ok);
    assert.equal((await a.get()).data()!.status, "declined_by_customer");

    const b = await mk();
    await b.update({"quote.validUntil": new Date(Date.now() - 1000)});
    const r = await call("acceptQuote", {requestId: b.id, termsVersion: "2026-12"}, customer);
    assert.equal(r.code, "FAILED_PRECONDITION");
    assert.equal((await b.get()).data()!.status, "expired");
  });
});

describe("papéis", () => {
  it("só admin altera papéis e o último admin não pode ser rebaixado", async () => {
    const admin = await createUser("admin1", "admin");
    const staff = await createUser("staff1", "staff");
    const victim = await createUser("alvo");

    assert.equal((await call("setUserRole", {uid: victim.uid, role: "staff"}, staff)).code, "PERMISSION_DENIED");
    assert.ok((await call("setUserRole", {uid: victim.uid, role: "staff"}, admin)).ok);
    assert.equal((await db.doc(`users/${victim.uid}`).get()).data()!.role, "staff");

    // admin1 é o único com role=admin em users/ neste ponto? (outros testes criam admin só no claim)
    const admins = await db.collection("users").where("role", "==", "admin").get();
    if (admins.size < 2) {
      const r = await call("setUserRole", {uid: admin.uid, role: "customer"}, admin);
      assert.equal(r.code, "FAILED_PRECONDITION");
    }
  });
});
