/** Fonte de conteúdo da Home. Hoje estático; na etapa de banco troca-se
 *  a implementação por leitura do Firestore (events, promotions, customizationOptions)
 *  mantendo a mesma assinatura. */
export async function getOffers() {
  return [
    { id: 'o1', name: 'Tapete mandala', priceCents: 18900, compareAtCents: 23900, slug: 'tapete-mandala' },
    { id: 'o2', name: 'Cesto organizador', priceCents: 8900, compareAtCents: 10900, slug: 'cesto-organizador' },
    { id: 'o3', name: 'Amigurumi coelho', priceCents: 6500, compareAtCents: null, slug: 'amigurumi-coelho' },
  ];
}
export async function getEvents() {
  return [
    { id: 'e1', title: 'Feira de Artesanato', startsAt: '2027-01-17', place: 'Orla da Atalaia, Aracaju' },
    { id: 'e2', title: 'Oficina de ponto baixo', startsAt: '2027-02-06', place: 'Ateliê Avesso' },
  ];
}
export async function getYarnOptions() {
  return ['Algodão', 'Barbante', 'Lã', 'Acrílico'];
}
