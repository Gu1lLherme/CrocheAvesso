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

## 2. Cloud Functions (código em `functions/`)
TypeScript, região `southamerica-east1`, Functions v2. O servidor é a fonte da verdade: preço, frete, estoque e valores cobrados são sempre recalculados lá.

| Função | Entrada | Faz |
|---|---|---|
| `createOrder` | `items[{productId,qty}]`, `shippingMethod`(`delivery`|`pickup`), `address?`, `payer{name,phone,cpf}` | valida preço/estoque, reserva estoque em transação, calcula frete de `settings/public`, numera (a partir de 1001), cria `orders/{id}` (`pending_payment`, expira em ≥ 30 min) e evento. CPF vai só para `users/{uid}/private/profile`. Retorna `{orderId, number, totalCents}` |
| `createPayment` | `orderId`, `method:"pix"` | decide o valor (pedido: total; encomenda: sinal, depois saldo com a peça `ready`), reaproveita Pix pendente válido, cria o Pix no Mercado Pago e grava `payments/{id}` |
| `mpWebhook` (HTTPS) | notificação do MP | valida assinatura (HMAC), **consulta** o pagamento na API, aplica de forma idempotente e confere o valor. Aprovado → `paid` (sinal → encomenda `in_production`); reembolsado → `refunded`; pagamento aprovado depois do pedido morrer → `refundRequired: true` |
| `cancelOrder` | `orderId` | dono, só em `pending_payment`; devolve estoque e cancela Pix pendente |
| `updateOrderStatus` | `orderId`, `status`, `trackingCode?` | equipe; destinos: `preparing, shipped, ready_for_pickup, delivered, cancelled`. Bloqueia envio/retirada com saldo pendente. `paid`/`refunded` só pelo webhook, `expired` só pelo job |
| `sendQuote` | `requestId, amountCents, depositPercent, estimatedDays, validityDays, notes?` | equipe; grava `quote`, status `quoted` |
| `acceptQuote` | `requestId, termsVersion` | cliente; confere versão dos termos e validade; cria pedido `type=custom` com `depositCents` (sem expiração) |
| `declineQuote` | `requestId` | cliente; `declined_by_customer` |
| `updateCustomRequestStatus` | `requestId, status` | equipe; `in_review, rejected_by_shop, cancelled, ready` |
| `setUserRole` | `uid, role` | admin; define a claim (impede remover o último admin) |
| `expireStale` (agendada, 5 min) | — | expira pedidos e orçamentos vencidos e devolve estoque |

**Reembolsos** são feitos no painel do Mercado Pago; o webhook marca o pedido como `refunded`. Pedidos com `refundRequired: true` pagaram depois de expirar/cancelar e precisam ser devolvidos por lá.

### 2.1 Publicar
```powershell
cd functions
npm install
npm test                      # testes de domínio
firebase deploy --only functions,firestore:rules,firestore:indexes,storage
```
O deploy exige que os dois segredos existam. Enquanto não tiver credenciais do Mercado Pago, grave um valor qualquer (`TODO`): tudo funciona exceto gerar Pix, que responde "Pagamentos ainda não configurados".
```powershell
firebase functions:secrets:set MP_ACCESS_TOKEN    # digite: TODO
firebase functions:secrets:set MP_WEBHOOK_SECRET  # digite: TODO
```
(Secret Manager é habilitado pelo próprio comando; faz parte do Blaze.)

### 2.2 Testes
- `npm test`: unidade (estados, frete, dinheiro).
- `npm run test:integration`: sobe os emuladores (Auth, Firestore, Functions) e roda o fluxo completo (pedido, estoque, cancelamento, pagamento idempotente, orçamento→sinal→saldo→envio, papéis). **Requer JDK 21+** (`JAVA_HOME`) e um arquivo `functions/.secret.local` com `MP_ACCESS_TOKEN=TODO` e `MP_WEBHOOK_SECRET=TODO` (ignorado pelo git).
- O contato real com o Mercado Pago (criar Pix, webhook assinado) **não é coberto** por testes: valide com credenciais de teste (§3).

### 2.3 Não implementado ainda
Promoções (`discountPercent`) não entram no preço do pedido; frete de encomenda é combinado no chat (R$ 0 no pedido); e-mails de notificação (RF-18).

## 3. Mercado Pago
1. **(você)** Criar conta e uma *aplicação* em mercadopago.com.br/developers. Use primeiro as **credenciais de teste** e usuários de teste.
2. Guarde o *Access Token* como segredo das Functions (nunca no app nem no repositório):
```powershell
firebase functions:secrets:set MP_ACCESS_TOKEN
firebase functions:secrets:set MP_WEBHOOK_SECRET
```
3. Configure a URL do webhook (a da função `mpWebhook`, mostrada ao fim do `firebase deploy`; formato `https://southamerica-east1-crocheavesso.cloudfunctions.net/mpWebhook`) em *Webhooks → Pagamentos* (evento *Pagamentos*) e copie o segredo de assinatura para `MP_WEBHOOK_SECRET`.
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

## 4.1 Problemas comuns
| Sintoma | Causa e solução |
|---|---|
| Vercel: "There was a permanent problem cloning the repo" | **Causa confirmada:** o repositório antigo (`AvessoCroche`) foi criado no formato de hash **SHA-256** (prévia do GitHub), que a Vercel não clona. O projeto foi migrado para `github.com/Gu1lLherme/CrocheAvesso` (SHA-1, histórico preservado). Na Vercel, conecte o projeto a esse repositório (4.3). Ao criar repositórios, mantenha o formato padrão SHA-1. |
| `/admin` volta para uma tela "Acesso restrito" | A conta está logada mas o token ainda não tem o papel `staff`/`admin`. Use **Atualizar permissões** ou **Sair e entrar de novo**. Se continuar, o `set-role.mjs` não foi aplicado a esse e-mail. |
| Catálogo fica girando para sempre | Falta índice composto no Firestore. `firebase deploy --only firestore:indexes --project crocheavesso` (espere ficar *Ativado* no Console). |
| `firebase deploy` diz que nenhum alvo bate | Rode na **raiz** do repositório, não em `apps/app` (lá há outro `firebase.json`, do flutterfire). |

## 4.3 Vercel: como fazer um deploy novo
**A. Pela interface.** Vercel → o projeto → *Settings → Git*: confira se aparece `Gu1lLherme/CrocheAvesso` e a branch de produção `main` (se aparecer o repositório antigo, *Disconnect* e conecte o novo). Depois um `git push` na `main` gera sozinho um deploy do commit novo. (Não use *Redeploy* de um deploy antigo.)

**B. Se o clone ainda falhar** (mesmo em commit novo). Reconecte a integração: GitHub → *Settings → Applications → Installed GitHub Apps → Vercel → Configure*, em *Repository access* inclua o `CrocheAvesso`; na Vercel, *Settings → Git → Disconnect* e conecte de novo (ou apague o projeto e use *Add New → Project → Import*).

**C. Sem depender do GitHub** (CLI da Vercel, usa o seu login). Na raiz do repositório:
```powershell
npm i -g vercel
vercel login
vercel deploy --prod
```
O build roda na Vercel com `scripts/vercel-build.sh` (instala o Flutter 3.47.4; a primeira vez leva alguns minutos).

## 4.4 Validação e mensagens de erro
- **Máscaras** (`core/utils/input_masks.dart`): CPF `000.000.000-00`, telefone `(00) 00000-0000` ou fixo, CEP `00000-000`, UF em maiúsculas, dinheiro `1.234,56` e campos numéricos. O app envia só dígitos ao servidor.
- **Validação no app** (`core/utils/validators.dart`): CPF com dígitos verificadores, telefone com DDD existente (celular precisa do 9), CEP, UF das 27 unidades, e-mail, nome com sobrenome, senha com 8+ caracteres, letras e números.
- **Validação no servidor** (`functions/src/lib/validate.ts`): repete CPF, telefone, CEP e UF em `createOrder`. O servidor nunca confia no app.
- **Erros**: a UI só mostra mensagens em português já escritas para o cliente. Erros técnicos (Firestore, índices, regras, exceções) viram "Algo deu errado. Tente novamente em instantes."; detalhes só no console em modo debug. Telas quebradas mostram um aviso genérico em vez do quadro cinza do Flutter.

## 4.5 Busca de endereço pelo CEP (checkout)
Ao digitar os 8 dígitos do CEP, o app busca o endereço e preenche rua, bairro, cidade e UF; o foco vai para o número. Se o CEP não existir ou as APIs estiverem fora, os campos aparecem para preenchimento manual. Código: `apps/app/lib/features/address/`.

| API | Custo / chave | Observação |
|---|---|---|
| **ViaCEP** (`viacep.com.br/ws/{cep}/json/`) | grátis, sem chave | **Principal.** Base dos Correios, CORS liberado, muito usada no Brasil. |
| **BrasilAPI** (`brasilapi.com.br/api/cep/v2/{cep}`) | grátis, sem chave | **Reserva** automática se o ViaCEP falhar. Agrega vários provedores. |
| OpenCEP (`opencep.com`) | grátis | Alternativa simples, sem fallback próprio. |
| AwesomeAPI CEP (`cep.awesomeapi.com.br`) | grátis (limite de uso) | Devolve também latitude/longitude (útil para frete por distância). |
| Correios (API oficial) | exige contrato | Só se a loja fechar contrato com os Correios (também dá cálculo de frete real). |

Rotas desconhecidas (ex.: `/pagina-que-nao-existe`) mostram `apps/site/404.html` (a Vercel usa esse arquivo automaticamente).

## 4.2 Desempenho (meta: conteúdo na tela em até 3 s)
- A Home (`/`) é HTML estático: abre quase instantânea.
- O app Flutter mostra uma **tela de espera** (logo + giro) desde o primeiro byte; ela some quando o Flutter desenha o primeiro quadro.
- `scripts/assemble-dist.mjs` injeta `modulepreload` do SDK do Firebase em `app.html` (versão lida do `firebase_core_web`), então os scripts baixam em paralelo ao `main.dart.js`.
- O estado de login é aguardado no `bootstrap` com escuta ativa (antes esperava 8 s à toa).
- Firestore com cache local (IndexedDB): na 2ª visita o catálogo aparece sem esperar a rede.
- Medido localmente (rede rápida): primeiro quadro em ~1,3 s. Em 4G espere ~2 a 3 s na primeira visita (≈ 0,8 MB do `main.dart.js` + CanvasKit pelo CDN do Google, em cache compartilhado).
- Próximas alavancas, se precisar: carregamento diferido (`deferred as`) do painel admin para tirar peso do app da loja, e build `--wasm`.

## 5. Checklist de "pronto para vender"
Estado verificado em 2026-12-07 (✅ feito · ⚠️ com problema · ⬜ pendente · ❔ não verificável por aqui).

- ❔ Blaze ativo + alerta de orçamento (a API do Secret Manager responde, indício de billing ligado; o alerta só você vê no Console)
- ⚠️ Auth, Firestore e Storage criados: Firestore ✅ (`avessodata`, `southamerica-east1`; o código já usa esse nome). Auth e Storage: ❔ confirmar no Console
- ✅ `flutterfire configure` feito e `firebase_options.dart` commitado (projeto `crocheavesso`, app web registrado)
- ⚠️ Rules publicadas (leitura pública do catálogo funciona). Índices: faltavam 3, já adicionados ao `firestore.indexes.json`; **rode** `firebase deploy --only firestore:indexes --project crocheavesso`
- ⬜ CORS do Storage aplicado (`firebase/storage-cors.json` ainda com `"*"`)
- ✅ Seed executada (categorias existem no banco). Admin: conferir que `/admin` abre depois de **Sair e entrar de novo**
- ⬜ Functions publicadas (§2.1) e testes de integração verdes (código pronto e testado em emulador; **nenhuma função publicada**, segredos `MP_*` ainda não criados)
- ⬜ Mercado Pago em teste → depois produção
- ⬜ Domínios autorizados no Auth e chave de API restrita
- ✅ WhatsApp e Instagram reais em `apps/site/js/config.js`
- ⬜ Termos de uso, privacidade e política de troca revisados por profissional

### Banco `avessodata` (não é o `(default)`)
O Firestore deste projeto se chama **`avessodata`**. Tudo já aponta para ele; se um dia mudar o nome, altere nos 4 lugares:
- `firebase.json` → `firestore.database` (regras e índices)
- `apps/app/lib/core/providers/firebase_providers.dart` → `firestoreDatabaseId`
- `functions/src/lib/admin.ts` → `FIRESTORE_DATABASE_ID`
- `scripts/firebase/seed.mjs` e `set-role.mjs`
Ao olhar o Console, selecione o banco `avessodata` no seletor de bancos. Comandos do CLI que leem o banco precisam de `--database avessodata`.
