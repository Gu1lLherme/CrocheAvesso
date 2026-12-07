// Dados iniciais: categorias, opções de personalização, configurações públicas e 3 produtos de exemplo.
//   node seed.mjs            (idempotente: usa ids fixos)
import { initializeApp, applicationDefault, getApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';

initializeApp({ credential: applicationDefault() });
const db = getFirestore(getApp(), 'avessodata'); // banco do projeto (não é o (default))
const now = FieldValue.serverTimestamp();
const batch = db.batch();

const categories = [
  ['tapetes', 'Tapetes'], ['cestos', 'Cestos'], ['amigurumis', 'Amigurumis'], ['almofadas', 'Almofadas'],
];
categories.forEach(([id, name], i) => batch.set(db.doc(`categories/${id}`), { name, slug: id, order: i, active: true }));

const options = [
  ['yarn', 'Algodão'], ['yarn', 'Barbante'], ['yarn', 'Lã'], ['yarn', 'Acrílico'],
  ['color', 'Terracota', '#A64B33'], ['color', 'Mostarda', '#D9A32B'], ['color', 'Azul', '#2F5F8F'],
  ['color', 'Verde-petróleo', '#1F6F6B'], ['color', 'Cru', '#EFE3C8'],
  ['size', 'Pequeno (até 30 cm)'], ['size', 'Médio (30–60 cm)'], ['size', 'Grande (60 cm+)'],
  ['texture', 'Ponto baixo'], ['texture', 'Pipoca'], ['texture', 'Pontilhado'],
];
options.forEach(([type, name, hex], i) =>
  batch.set(db.doc(`customizationOptions/${type}-${i}`), { type, name, hex: hex ?? null, priceDeltaCents: 0, active: true, order: i }));

batch.set(db.doc('settings/public'), {
  pickup: { enabled: true, address: 'Ateliê Avesso — Aracaju/SE (combinar horário)' },
  shippingRates: [
    { id: 'se', label: 'Entrega em Sergipe', regionUF: ['SE'], priceCents: 1500, estimatedDays: 4 },
    { id: 'br', label: 'Correios (Brasil)', regionUF: [], priceCents: 2900, estimatedDays: 9 },
  ],
  freeShippingOverCents: 25000,
  termsVersion: '2026-12',
}, { merge: true });

batch.set(db.doc('settings/store'), { pixExpirationMinutes: 30, quoteValidityDays: 7, defaultDepositPercent: 50, paymentsEnabled: true }, { merge: true });
batch.set(db.doc('settings/site'), {
  hero: { title: 'O avesso do crochê é onde mora o carinho.', subtitle: 'Decoração e presentes feitos à mão.', ctaLabel: 'Ver a loja' },
  contacts: { whatsapp: '', instagram: '' },
}, { merge: true });

const products = [
  ['tapete-mandala', 'Tapete mandala', 'tapetes', 18900, 23900, 3, true],
  ['cesto-organizador', 'Cesto organizador', 'cestos', 8900, 10900, 8, true],
  ['amigurumi-coelho', 'Amigurumi coelho', 'amigurumis', 6500, null, 5, false],
];
products.forEach(([slug, name, categoryId, priceCents, compareAtCents, stock, customizable]) =>
  batch.set(db.doc(`products/${slug}`), {
    name, slug, description: `${name} feito à mão em crochê.`, categoryId, priceCents, compareAtCents,
    images: [], trackStock: true, stock, lowStockThreshold: 2, leadTimeDays: 0, customizable, featured: true, active: true,
    searchTokens: name.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').split(/\s+/).flatMap((w) => [...Array(Math.min(w.length, 12))].map((_, i) => w.slice(0, i + 1))),
    createdAt: now, updatedAt: now,
  }, { merge: true }));

await batch.commit();
console.log('Seed concluído.');
