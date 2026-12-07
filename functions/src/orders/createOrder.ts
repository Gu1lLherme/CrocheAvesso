import {FieldValue, Timestamp} from "firebase-admin/firestore";
import {onCall} from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import {db} from "../lib/admin";
import {invalid, precondition} from "../lib/errors";
import {requireCaller} from "../lib/guards";
import {addOrderEvent, OrderItemDoc, readNextOrderNumber} from "../lib/orderOps";
import {asObject, int, isValidBrPhone, isValidCpf, isValidUf, oneOf, onlyDigits, str} from "../lib/validate";
import {PublicSettings, quoteShipping} from "../domain/shipping";

/**
 * Cria o pedido a partir do carrinho. O servidor é a fonte da verdade: preço, estoque e
 * frete são lidos do Firestore; nada de valor monetário vem do cliente.
 */
export const createOrder = onCall(async (req) => {
  const caller = requireCaller(req);
  const data = asObject(req.data);

  const rawItems = data.items;
  if (!Array.isArray(rawItems) || rawItems.length < 1 || rawItems.length > 30) throw invalid("Carrinho vazio ou grande demais.");
  const wanted = new Map<string, number>();
  for (const raw of rawItems) {
    const it = asObject(raw, "item");
    const id = str(it.productId, "productId", {max: 128});
    const qty = int(it.qty, "quantidade", 1, 20);
    wanted.set(id, (wanted.get(id) ?? 0) + qty);
  }

  const method = oneOf(data.shippingMethod, "shippingMethod", ["delivery", "pickup"] as const);
  const payer = asObject(data.payer, "os dados do pagador");
  const payerName = str(payer.name, "nome", {min: 3, max: 120});
  const payerPhone = onlyDigits(str(payer.phone, "telefone", {min: 10, max: 20}));
  if (!isValidBrPhone(payerPhone)) throw invalid("Telefone inválido. Informe com DDD.");
  const cpf = onlyDigits(str(payer.cpf, "CPF", {max: 20}));
  if (!isValidCpf(cpf)) throw invalid("CPF inválido.");

  let address: Record<string, string> | null = null;
  if (method === "delivery") {
    const a = asObject(data.address, "o endereço");
    address = {
      recipient: str(a.recipient, "destinatário", {max: 120}),
      zip: onlyDigits(str(a.zip, "CEP", {max: 12})),
      street: str(a.street, "rua", {max: 160}),
      number: str(a.number, "número", {max: 20}),
      complement: str(a.complement, "complemento", {optional: true, max: 80}),
      district: str(a.district, "bairro", {max: 80}),
      city: str(a.city, "cidade", {max: 80}),
      state: str(a.state, "UF", {min: 2, max: 2}).toUpperCase(),
    };
    if (address.zip.length !== 8 || address.zip === "00000000") throw invalid("CEP inválido.");
    if (!isValidUf(address.state)) throw invalid("UF inválida.");
  }

  const orderRef = db.collection("orders").doc();

  const result = await db.runTransaction(async (tx) => {
    // ---- leituras ----
    const productRefs = [...wanted.keys()].map((id) => db.doc(`products/${id}`));
    const [productSnaps, publicSnap, storeSnap, counter] = await Promise.all([
      tx.getAll(...productRefs),
      tx.get(db.doc("settings/public")),
      tx.get(db.doc("settings/store")),
      readNextOrderNumber(tx),
    ]);
    const settings = (publicSnap.data() ?? {}) as PublicSettings;
    const pixMinutes = Math.max(30, (storeSnap.data()?.pixExpirationMinutes as number | undefined) ?? 30);

    // ---- regras ----
    const items: OrderItemDoc[] = [];
    let subtotal = 0;
    for (const snap of productSnaps) {
      const qty = wanted.get(snap.id)!;
      const p = snap.data();
      if (!snap.exists || !p || p.active !== true) throw precondition("Um item do carrinho não está mais disponível.");
      const track = p.trackStock !== false;
      if (track && (p.stock as number) < qty) throw precondition(`Estoque insuficiente para "${p.name}" (restam ${p.stock}).`);
      items.push({
        productId: snap.id,
        name: p.name as string,
        imageUrl: ((p.images as string[] | undefined) ?? [])[0] ?? null,
        unitCents: p.priceCents as number,
        qty,
        trackStock: track,
      });
      subtotal += (p.priceCents as number) * qty;
    }

    let shippingCents = 0;
    let estimatedDays: number | null = null;
    if (method === "pickup") {
      if (settings.pickup?.enabled === false || !settings.pickup) throw precondition("Retirada indisponível.");
    } else {
      const q = quoteShipping(settings, address!.state, subtotal);
      if (!q) throw precondition("Ainda não entregamos nessa região.");
      shippingCents = q.priceCents;
      estimatedDays = q.days;
    }
    const total = subtotal + shippingCents;
    const expiresAt = Timestamp.fromMillis(Date.now() + pixMinutes * 60_000);

    // ---- escritas ----
    for (const snap of productSnaps) {
      const it = items.find((i) => i.productId === snap.id)!;
      if (it.trackStock) tx.update(snap.ref, {stock: FieldValue.increment(-it.qty), updatedAt: FieldValue.serverTimestamp()});
    }
    tx.set(counter.ref, {value: counter.next});
    tx.set(orderRef, {
      number: counter.next,
      userId: caller.uid,
      type: "stock",
      status: "pending_payment",
      items,
      subtotalCents: subtotal,
      shippingCents,
      discountCents: 0,
      totalCents: total,
      paidCents: 0,
      shipping: {method, address, estimatedDays, trackingCode: null},
      payerSnapshot: {name: payerName, email: caller.email, phone: payerPhone},
      customRequestId: null,
      expiresAt,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    addOrderEvent(tx, orderRef, {from: null, to: "pending_payment", actorUid: caller.uid, actorRole: caller.role});
    return {number: counter.next, totalCents: total};
  });

  // CPF fica só no perfil privado do usuário (nunca no pedido).
  await db.doc(`users/${caller.uid}/private/profile`).set({cpf, updatedAt: FieldValue.serverTimestamp()}, {merge: true});

  logger.info("order created", {orderId: orderRef.id, uid: caller.uid, ...result});
  return {orderId: orderRef.id, ...result};
});
