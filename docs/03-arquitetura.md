# 03 · Arquitetura e Clean Code

## 1. Visão geral

```
Flutter (Web/Mobile) ──► Firestore / Storage / Auth   (leitura direta, protegida por Rules)
        │
        └──► Cloud Functions (callable/HTTP) ──► Mercado Pago API
                  ▲                                   │
                  └────────── webhook ◄───────────────┘
```
Regra de ouro: **leitura direto do Firestore, escrita sensível só via Functions**.

## 2. Camadas (feature-first + Clean Architecture) em apps/app

```
apps/app/lib/
  main.dart                  # só chama bootstrap()
  app/                       # App widget, router, tema, bootstrap/DI
  core/                      # sem dependência de features
    error/    failure.dart, result.dart
    utils/    money.dart, slugify.dart
    constants/ firestore_paths.dart
  features/
    <feature>/               # auth, catalog, cart, checkout, orders,
      domain/                #   custom_orders, marketing, admin
        entities/            # Dart puro, imutável, regras de negócio
        repositories/        # contratos (abstract interface class)
        usecases/            # 1 classe = 1 caso de uso
      data/
        models/              # DTO ⇄ Entity (fromFirestore/toMap)
        datasources/         # Firestore/Functions (única camada que importa firebase_*)
        repositories/        # implementa contratos, converte exceção → Failure
      presentation/
        providers/           # Riverpod (controllers/notifiers)
        pages/  widgets/
```

**Regra de dependência**: `presentation → domain ← data`. `domain` não importa Flutter nem Firebase.

## 3. Convenções de Clean Code adotadas
- **Nomes reveladores** em português de domínio nas entidades (`Pedido`) ou inglês consistente — **decisão: código em inglês, textos de UI em pt-BR** (l10n).
- **Funções pequenas**, 1 responsabilidade; widgets ≤ ~80 linhas, extrair subwidgets (classes, não métodos `_buildX`).
- **Sem exceções vazando**: repositórios retornam `Result<T>` (`Success`/`Err` com `Failure` tipada); UI faz `switch` exaustivo (sealed classes do Dart 3).
- **Imutabilidade**: entidades `final`, `copyWith`, `Equatable`.
- **Dinheiro**: `Money` (centavos `int`) — nunca `double`.
- **Injeção de dependência** via Riverpod `Provider`s; datasources e repositórios substituíveis em teste.
- **Sem lógica em widgets**: lógica em UseCases/Notifiers.
- **Máquina de estados** de pedido/encomenda no `domain` (`OrderStatus.canTransitionTo`), espelhada nas Functions.
- Lints: `flutter_lints` + `prefer_const_constructors`, `always_use_package_imports`, `avoid_print`.
- Commits convencionais (`feat:`, `fix:`, `docs:`), PRs pequenos, 1 feature por branch.

## 4. Testes
| Nível | O quê | Ferramenta |
|---|---|---|
| Unit | entidades, `Money`, transições de status, use cases | `flutter_test`, `mocktail` |
| Rules | permissões por papel | Firebase Emulator + `@firebase/rules-unit-testing` |
| Functions | `createOrder`, webhook idempotente | Emulator + jest |
| Widget/Golden | páginas críticas (carrinho, checkout) | `flutter_test` |
| E2E | compra Pix sandbox | Emulator + Mercado Pago sandbox |

## 5. Cloud Functions (contrato)

| Function | Tipo | Quem chama | Faz |
|---|---|---|---|
| `createOrder` | callable | cliente | valida, reserva estoque, cria pedido |
| `createPayment` | callable | cliente | cria pagamento Pix/cartão no MP |
| `mpWebhook` | HTTPS | Mercado Pago | confirma pagamento, atualiza pedido |
| `submitCustomRequest` | callable | cliente | valida e cria encomenda |
| `sendQuote` | callable | staff/admin | grava orçamento, notifica |
| `acceptQuote` / `declineQuote` | callable | cliente | gera pedido + sinal / recusa |
| `updateOrderStatus` | callable | staff/admin | aplica transição válida + evento |
| `setUserRole` | callable | admin | define custom claim |
| `expireStaleOrders` | scheduler | — | expira pedidos/orçamentos, devolve estoque |

Linguagem sugerida: TypeScript, diretório `functions/`. Contrato completo (entradas/saídas) em [06-firebase-setup.md](06-firebase-setup.md#2-cloud-functions-próxima-etapa-de-desenvolvimento). Além das acima, o app usa `cancelOrder`, `declineQuote` e `updateCustomRequestStatus`.

## 6. Roteiro de entrega (incrementos)
1. **Fundação** (este commit): projeto, docs, schema, rules, core, router, tema.
2. **Catálogo + Home**: leitura de produtos/eventos/ofertas, páginas públicas.
3. **Auth + Carrinho**: login, papéis, carrinho com merge.
4. **Checkout + Pix**: Functions `createOrder`/`createPayment`/webhook (sandbox).
5. **Pedidos do cliente** + admin de pedidos.
6. **Encomendas personalizadas** (form, orçamento, chat, sinal/saldo).
7. **Admin de conteúdo/produtos/config**.
8. Hardening: testes de rules, App Check, SEO, Crashlytics, deploy Hosting.

## 7. Como configurar o Firebase
```powershell
npm i -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
cd apps/app; flutterfire configure --project=<id-dev>   # gera lib/firebase_options.dart
firebase deploy --only firestore:rules,firestore:indexes,storage
firebase emulators:start
```
