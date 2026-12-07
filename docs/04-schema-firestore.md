# 04 · Schema do banco (Cloud Firestore)

Convenções: valores monetários em **centavos (int)**; datas como `Timestamp`; ids de documento = id automático, exceto quando indicado; `createdAt`/`updatedAt` em todo documento mutável. 🔒 = escrita apenas por Cloud Functions/Admin SDK.

```
users/{uid}                              perfil público do usuário
  addresses/{addressId}                  endereços de entrega
  private/{doc}                          CPF, consentimentos (só o dono lê)
carts/{uid}                              carrinho do usuário logado
categories/{categoryId}
products/{productId}
customizationOptions/{optionId}          fios, cores, tamanhos, texturas
orders/{orderId}                    🔒   pedidos
  events/{eventId}                  🔒   linha do tempo
payments/{paymentId}                🔒   pagamentos (Mercado Pago)
customRequests/{requestId}               encomendas personalizadas
  messages/{messageId}                   chat da encomenda
events/{eventId}                         eventos de marketing
promotions/{promotionId}                 ofertas/banners
settings/{site|store}                    conteúdo e configurações
counters/{name}                     🔒   sequências (nº do pedido)
auditLogs/{logId}                   🔒   ações administrativas
```

## users/{uid}
| campo | tipo | nota |
|---|---|---|
| displayName | string | |
| email | string | |
| phone | string? | E.164 |
| photoUrl | string? | |
| role | string | `customer` \| `staff` \| `admin` 🔒 (espelho da claim) |
| disabled | bool | 🔒 |
| createdAt / updatedAt | timestamp | |

`users/{uid}/addresses/{id}`: `label, recipient, zip, street, number, complement?, district, city, state(UF), isDefault`.
`users/{uid}/private/profile`: `cpf, termsAcceptedVersion, termsAcceptedAt, marketingOptIn`.

## carts/{uid}
`items: [{ productId, qty, customization? }]`, `updatedAt`. (Preço **não** é guardado: sempre lido do produto.)

## categories/{id}
`name, slug, order(int), imageUrl?, active`.

## products/{id}
| campo | tipo | nota |
|---|---|---|
| name, slug | string | `slug` único (checado na Function/admin) |
| description | string | |
| categoryId | string | → categories |
| priceCents | int | |
| compareAtCents | int? | preço "de" |
| images | string[] | URLs do Storage; [0] = capa |
| attributes | map | `material, widthCm, heightCm, depthCm, weightG, care` |
| trackStock | bool | false = sob demanda |
| stock | int | 🔒 decrementado por `createOrder` |
| lowStockThreshold | int | alerta no dashboard |
| leadTimeDays | int | prazo de produção (sob demanda) |
| customizable | bool | exibe "Personalizar" |
| featured, active | bool | |
| searchTokens | string[] | prefixos do nome em minúsculas, sem acento (busca simples) |
| createdAt / updatedAt | timestamp | |

## customizationOptions/{id}
`type` (`yarn`\|`color`\|`size`\|`texture`), `name`, `hex?` (cor), `dimensions?` ({widthCm,heightCm}), `imageUrl?` (amostra), `priceDeltaCents` (default 0), `active`, `order`.

## orders/{id} 🔒
| campo | tipo | nota |
|---|---|---|
| number | int | sequência legível (counters/orders) |
| userId | string | |
| type | string | `stock` \| `custom` |
| status | string | ver máquina de estados |
| items | array | `[{productId?, name, imageUrl, unitCents, qty, customization?}]` — **snapshot** |
| subtotalCents, shippingCents, discountCents, totalCents | int | |
| paidCents | int | soma dos pagamentos aprovados |
| shipping | map | `method(delivery\|pickup), carrier?, address{...snapshot}, trackingCode?, estimatedDays?` |
| customRequestId | string? | quando `type=custom` |
| payerSnapshot | map | `name, email, phone` |
| expiresAt | timestamp? | validade do Pix (pending_payment); `null` em encomendas |
| depositCents | int? | só `type=custom`: sinal a pagar antes de produzir |
| refundRequired | bool? | 🔒 pagamento aprovado depois do pedido expirar/cancelar: devolver no Mercado Pago |
| createdAt / updatedAt | timestamp | |

`orders/{id}/events/{e}`: `from, to, actorUid, actorRole, note?, at`.

## payments/{id} 🔒
`orderId, userId, provider("mercadopago"), providerPaymentId (único), kind ("full"\|"deposit"\|"balance"), method ("pix"\|"card"), status ("pending"\|"approved"\|"rejected"\|"refunded"\|"expired"), amountCents, pix{qrCode, qrCodeBase64, expiresAt}?, rawStatusDetail?, createdAt, updatedAt`.

## customRequests/{id}
| campo | tipo | nota |
|---|---|---|
| userId | string | |
| contact | map | `name, email, phone` |
| status | string | `new, in_review, quoted, accepted, in_production, ready, shipped, delivered, declined_by_customer, rejected_by_shop, expired, cancelled` |
| spec | map | `pieceType, description, yarnName?, colorNames[], sizeText?, textureName?, desiredDate?, budgetText?, referenceImages[]` (nomes gravados direto: a encomenda não quebra se a opção for removida) |
| quote | map? | 🔒 `amountCents, depositPercent, estimatedDays, validUntil, notes, termsVersion, acceptedAt?` |
| orderId | string? | 🔒 gerado em `acceptQuote` |
| assignedTo | string? | uid do atendente |
| createdAt / updatedAt | timestamp | |

`messages/{id}`: `authorUid, authorRole, text?, imageUrls[], createdAt`.

## events/{id}
`title, description, startsAt, endsAt?, location{name,address,mapsUrl?}, imageUrl?, published, createdAt`.

## promotions/{id}
`title, subtitle?, bannerUrl, productIds[], discountPercent? , startsAt, endsAt, active`. *(O preço promocional é aplicado no servidor ao criar o pedido, a partir de `discountPercent` vigente.)*

## settings/site
`hero{title,subtitle,imageUrl,ctaLabel}, about{title,text,imageUrl}, contacts{whatsapp,email,instagram,facebook}, seo{title,description}`.

## settings/public (leitura pública)
`pickup{enabled,address}, shippingRates[{id,label,regionUF[],priceCents,estimatedDays}], freeShippingOverCents?, termsVersion`. É o que o checkout lê para exibir o frete; o servidor recalcula a partir deste mesmo documento.

## settings/store (só equipe)
`pixExpirationMinutes(30), quoteValidityDays(7), defaultDepositPercent(50), paymentsEnabled`.

## Índices compostos (firestore.indexes.json)
- `products`: `active ↑ + createdAt ↓` (catálogo) · `trackStock ↑ + stock ↑` (estoque baixo) · `active ↑ + categoryId ↑ + createdAt ↓` · `active ↑ + featured ↓ + createdAt ↓` · `active ↑ + priceCents ↑`
- `orders`: `userId ↑ + createdAt ↓` · `status ↑ + createdAt ↓` · `status ↑ + expiresAt ↑` (job de expiração)
- `customRequests`: `userId ↑ + createdAt ↓` · `status ↑ + createdAt ↓` · `status ↑ + quote.validUntil ↑`
- `categories`: `active ↑ + order ↑`
- `events`: `published ↑ + startsAt ↑`
- `promotions`: `active ↑ + endsAt ↑`

## Storage
```
products/{productId}/{file}              leitura pública, escrita admin
customRequests/{requestId}/{uid}/{file}  leitura dono+staff, escrita dono (≤5 MB, image/*)
site/{file}                              leitura pública, escrita admin
```

## Decisões de modelagem
- **Snapshot em pedidos**: preço/nome do produto mudam, o pedido não.
- **Pagamentos em coleção separada**: suportam sinal+saldo e reembolso parcial sem inflar o pedido.
- **Carrinho sem preço**: evita dados obsoletos e adulteração.
- **Roles em custom claim**: rules baratas (sem `get()` por requisição).
- **Mensagens em subcoleção**: paginação e rules próprias sem reler a encomenda inteira.
