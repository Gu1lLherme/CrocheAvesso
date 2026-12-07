# 06 · O que fazer no Firebase, Vercel e Mercado Pago

Ordem recomendada. Itens marcados **(você)** exigem o seu login/cartão, eu não consigo fazer por você.

## 1. Firebase

### 1.1 Projeto
1. **(você)** Console Firebase → *Adicionar projeto* (`avesso-croche-dev`). Para produção, crie um segundo (`avesso-croche`) depois; comece só com um.
2. **Functions e Storage exigem o plano Blaze** (pago por uso, com cota gratuita). Ative em *Uso e faturamento*. Sem isso o checkout, os orçamentos e o upload de imagens não funcionam.
3. Defina um **alerta de orçamento** (ex.: R$ 30) no Google Cloud Billing.

### 1.2 Serviços (Console)
| Serviço | Ação |
|---|---|
| **Authentication** | *Começar* → ativar **E-mail/senha**. Em *Configurações → Domínios autorizados* adicione `localhost`, o domínio da Vercel (`<projeto>.vercel.app`) e o domínio próprio. |
| **Firestore** | *Criar banco de dados* → modo **produção** → região **`southamerica-east1`** (São Paulo). |
| **Storage** | *Começar* → modo produção → mesma região. |
| **Functions** | Região `southamerica-east1` (o app já chama essa região: `functionsRegion` em `core/providers/firebase_providers.dart`). |

### 1.3 Ligar o app Flutter ao projeto
```powershell
npm i -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
cd apps/app
flutterfire configure --project=<id-do-projeto> --platforms=web
```
Isso **substitui** `apps/app/lib/firebase_options.dart` (hoje um placeholder). **Faça commit dele**: as chaves de app web do Firebase são públicas por design; quem protege os dados são as Rules. Depois, no Google Cloud → *APIs e serviços → Credenciais*, restrinja a chave de navegador aos seus domínios (referenciadores HTTP).

### 1.4 Publicar regras e índices
Na raiz do repositório:
```powershell
firebase use <id-do-projeto>
firebase deploy --only firestore,storage
```
(`firestore.rules`, `firestore.indexes.json`, `storage.rules`.) Os índices levam alguns minutos para ficar prontos; até lá, algumas listas mostram erro de índice.

### 1.5 CORS do Storage (para as fotos aparecerem no Flutter Web)
```powershell
gcloud storage buckets update gs://<bucket> --cors-file=firebase/storage-cors.json
```
O nome do bucket aparece no Console → Storage (ex.: `avesso-croche-dev.firebasestorage.app`). Depois, troque `"origin": ["*"]` pelos seus domínios.

### 1.6 Primeiro administrador
1. Abra o app (`/cadastrar`) e crie a **sua** conta.
2. **(você)** Console → Configurações do projeto → *Contas de serviço* → *Gerar nova chave privada*. Guarde **fora do repositório**.
3. Rode:
```powershell
cd scripts/firebase
npm install
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\caminho\fora\do\repo\chave.json"
node set-role.mjs seu@email.com admin
node seed.mjs        # categorias, opções de personalização, frete e 3 produtos de exemplo
```
4. Saia e entre de novo no app: o papel vem da *custom claim* no token. A partir daí `/admin` abre.
5. Para uma atendente: peça que ela crie conta e rode `node set-role.mjs email staff`.

### 1.7 Dados que o painel ainda não edita
`settings/public` (frete, retirada, frete grátis, versão dos termos) é criado pelo `seed.mjs`. Edite no Console do Firestore até a tela *Configurações* existir. Formato:
```json
{ "pickup": { "enabled": true, "address": "…" },
  "shippingRates": [{ "id": "se", "label": "Entrega em Sergipe", "regionUF": ["SE"], "priceCents": 1500, "estimatedDays": 4 }],
  "freeShippingOverCents": 25000, "termsVersion": "2026-12" }
```
`regionUF: []` significa "todas as UFs"; a primeira faixa que casar vence.

## 2. Cloud Functions (próxima etapa de desenvolvimento)
O app já chama estas funções (callable, região `southamerica-east1`). **Enquanto não existirem, criar pedido, pagar, orçamento e mudar status falham com "not-found"**. Leitura de catálogo, cadastro, login, cadastro de produtos e envio de encomendas funcionam sem elas.

| Função | Entrada | Faz |
|---|---|---|
| `createOrder` | `items[{productId,qty}]`, `shippingMethod`(`delivery`\|`pickup`), `address?`, `payer{name,phone,cpf}` | valida preços/estoque, reserva estoque em transação, calcula frete a partir de `settings/public`, cria `orders/{id}` e evento. Retorna `{orderId}` |
| `createPayment` | `orderId`, `method:"pix"` | cria o pagamento Pix no Mercado Pago, grava `payments/{id}` com `pix{qrCode,qrCodeBase64,expiresAt}` |
| `mpWebhook` (HTTPS) | notificação do MP | valida assinatura, **consulta** o pagamento na API, atualiza `payments` e move o pedido para `paid` (idempotente) |
| `cancelOrder` | `orderId` | cliente cancela só em `pending_payment`; devolve estoque |
| `updateOrderStatus` | `orderId`, `status`, `trackingCode?` | staff/admin; aplica só transições válidas ([order_status.dart](../apps/app/lib/features/orders/domain/entities/order_status.dart)); grava evento |
| `sendQuote` | `requestId, amountCents, depositPercent, estimatedDays, validityDays, notes?` | staff/admin; grava `quote` e muda para `quoted` |
| `acceptQuote` | `requestId, termsVersion` | cliente; cria pedido `type=custom` + pagamento do sinal; muda para `accepted` |
| `declineQuote` | `requestId` | cliente; muda para `declined_by_customer` |
| `updateCustomRequestStatus` | `requestId, status` | staff/admin; transições de [custom_request_status.dart](../apps/app/lib/features/custom_orders/domain/entities/custom_request_status.dart) |
| `setUserRole` | `uid, role` | admin; define claim (substitui o script) |
| `expireStaleOrders` (agendada) | — | expira pedidos/orçamentos vencidos e devolve estoque |

## 3. Mercado Pago
1. **(você)** Criar conta e uma *aplicação* em mercadopago.com.br/developers. Use primeiro as **credenciais de teste** e usuários de teste.
2. Guarde o *Access Token* como segredo das Functions (nunca no app nem no repositório):
```powershell
firebase functions:secrets:set MP_ACCESS_TOKEN
firebase functions:secrets:set MP_WEBHOOK_SECRET
```
3. Configure a URL do webhook (a da função `mpWebhook`) em *Webhooks → Pagamentos* e copie o segredo de assinatura.
4. Para Pix em produção a conta precisa ter **chave Pix cadastrada** e a aplicação aprovada para credenciais de produção.

## 4. Vercel
1. **(você)** Importar o repositório (GitHub) em vercel.com → *Add New Project*.
2. *Root Directory*: raiz do repositório. *Framework Preset*: **Other**. O `vercel.json` já define build (`scripts/vercel-build.sh`) e saída (`dist/`). Não precisa sobrescrever nada.
3. *Environment Variables* (opcional): `FLUTTER_VERSION` (padrão `3.47.4`).
4. O primeiro build baixa o Flutter (≈ 3–6 min). Se estourar o limite do plano, use a alternativa: construir no GitHub Actions e publicar com `vercel deploy --prebuilt`.
5. Adicione o domínio da Vercel em **Firebase → Authentication → Domínios autorizados** (item 1.2).

### URLs resultantes (mesmo domínio)
| URL | O que abre |
|---|---|
| `/` | Home (HTML/CSS/JS) |
| `/loja`, `/loja/<slug>`, `/carrinho`, `/checkout`, `/entrar`, `/cadastrar`, `/conta/*`, `/encomenda/nova` | Loja (Flutter) |
| `/admin`, `/admin/*` | Painel (Flutter; exige login com papel `staff`/`admin`) |

Como funciona: `scripts/assemble-dist.mjs` junta o site e o build do Flutter em `dist/` (o `index.html` do Flutter vira `app.html`), e o `vercel.json` reescreve as rotas do app para `app.html`. Teste local idêntico:
```powershell
./scripts/build-web.ps1
node scripts/serve-dist.mjs 5002    # http://localhost:5002
```

## 5. Checklist de "pronto para vender"
- [ ] Blaze ativo + alerta de orçamento
- [ ] Auth, Firestore e Storage criados (São Paulo)
- [ ] `flutterfire configure` feito e `firebase_options.dart` commitado
- [ ] Rules e índices publicados
- [ ] CORS do Storage aplicado
- [ ] Admin criado e `seed.mjs` executado
- [ ] Functions implementadas e publicadas (§2)
- [ ] Mercado Pago em teste → depois produção
- [ ] Domínios autorizados no Auth e chave de API restrita
- [ ] WhatsApp/Instagram reais em `apps/site/js/config.js`
- [ ] Termos de uso, privacidade e política de troca revisados por profissional
