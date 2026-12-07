# 02 · Operação de vendas, páginas e fluxos

## 1. Mapa de rotas

Hospedagem única na Vercel: `/` é a Home estática; todo o resto é o app Flutter (go_router, URLs sem `#`). Detalhes em [06-firebase-setup.md](06-firebase-setup.md#4-vercel).

| Endpoint | Rota | Acesso | Conteúdo |
|---|---|---|---|
| **1 · Home** (HTML/JS) | `/` | público | hero, ofertas, eventos, sobre, CTA "Encomenda personalizada" |
| | `/encomenda/nova` | login | formulário de encomenda personalizada |
| **2 · Loja** | `/loja` | público | catálogo (busca/filtros) |
| | `/loja/:slug` | público | detalhe do produto |
| | `/carrinho` | público | carrinho |
| | `/checkout` | cliente | endereço → frete → pagamento |
| | `/checkout/pix/:orderId` | cliente | QR Code + espera de confirmação |
| | `/conta/pedidos` · `/conta/pedidos/:id` | cliente | histórico e linha do tempo |
| | `/conta/encomendas` · `/conta/encomendas/:id` | cliente | status, orçamento, chat |
| | `/conta/enderecos` · `/conta/perfil` | cliente | dados da conta |
| | `/entrar` · `/cadastrar` | visitante | autenticação |
| **3 · Admin** | `/admin` | staff/admin | dashboard |
| | `/admin/pedidos` · `/:id` | staff/admin | gestão de pedidos |
| | `/admin/encomendas` · `/:id` | staff/admin | fila, orçamento, chat |
| | `/admin/produtos` · `/:id` | admin (staff: só estoque) | CRUD |
| | `/admin/personalizacao` | admin | fios, cores, tamanhos, texturas |
| | `/admin/conteudo` | admin | home, eventos, ofertas |
| | `/admin/configuracoes` | admin | frete, Pix, dados da loja |
| | `/admin/usuarios` | admin | papéis |

Guarda de rota (`redirect`): lê o papel do `AuthState`; visitante em rota protegida → `/entrar?from=<rota>`; cliente em `/admin/*` → `/`; staff em rotas só-admin → `/admin`.

## 2. Fluxo A — Compra de produto em estoque

```mermaid
flowchart TD
  A[Home / Loja] --> B[Detalhe do produto]
  B -->|Adicionar| C[Carrinho]
  C -->|Finalizar| D{Logado?}
  D -- não --> E[Entrar / Cadastrar] --> F
  D -- sim --> F[Checkout: endereço + frete]
  F --> G[Escolher Pix ou Cartão]
  G -->|callable createOrder| H[(Server: valida preço e estoque,\nreserva estoque, cria order pending_payment)]
  H --> I[callable createPayment → Mercado Pago]
  I -->|Pix| J[Tela QR Code, ouve orders/id]
  I -->|Cartão| K[Checkout Mercado Pago / token do cartão]
  J --> L{Webhook approved?}
  K --> L
  L -- sim --> M[order = paid, notifica cliente e atelier]
  L -- expirou --> N[order = expired, estoque devolvido]
  M --> O[Admin: preparing → shipped + rastreio]
  O --> P[delivered]
```

Pontos-chave de implementação
1. O app **nunca** grava em `orders`/`payments`; chama `createOrder` (Function) com `{items:[{productId, qty}], addressId, shippingMethodId}`.
2. `createOrder` roda em **transação**: lê produtos, recalcula total, confere estoque, decrementa, grava `orders/{id}` + evento.
3. `createPayment` chama a API do Mercado Pago com o Access Token (Secret Manager) e grava `payments/{id}`.
4. `mpWebhook` (HTTPS) valida assinatura, **consulta o pagamento na API** (não confia no corpo), atualiza `payments` e `orders` de forma idempotente (`providerPaymentId` único).
5. A UI só observa `orders/{id}` (stream); nenhuma lógica de "pago" no cliente.

## 3. Fluxo B — Encomenda personalizada

```mermaid
sequenceDiagram
  actor C as Cliente
  participant App
  participant FS as Firestore/Functions
  actor S as Atendente/Admin
  C->>App: Preenche especificação + fotos
  App->>FS: customRequests (status=new)
  FS-->>S: aparece na fila /admin/encomendas
  S->>FS: marca in_review, conversa por mensagens
  S->>FS: envia orçamento (valor, prazo, sinal%, validade) → quoted
  FS-->>C: notificação + e-mail
  alt aceita
    C->>FS: callable acceptQuote (aceita termos)
    FS->>FS: cria order type=custom + payment "sinal"
    C->>App: paga sinal (Pix/cartão)
    FS->>FS: webhook → in_production
    S->>FS: ready → cobra saldo (payment "saldo")
    C->>App: paga saldo → webhook
    S->>FS: shipped + rastreio → delivered
  else recusa / expira
    C->>FS: declined_by_customer (ou job marca expired)
  end
```

Formulário de especificação (campos → `customRequests.spec`)
- **Peça**: categoria (amigurumi, tapete, almofada, cesto, vestuário, outro) ou "baseado em produto X".
- **Fio**: material (algodão, barbante, lã, acrílico...) — lista de `customizationOptions(type=yarn)`.
- **Cor(es)**: múltipla seleção de `type=color` (com amostra) ou texto livre.
- **Tamanho**: opções predefinidas **ou** medidas livres (cm).
- **Textura/ponto**: `type=texture` (ponto baixo, pipoca, fantasia...).
- Descrição livre, fotos de referência (até 5, 5 MB cada, Storage), data desejada, faixa de orçamento.

## 4. Operação diária (visão do atelier)

| Momento | Ação no painel |
|---|---|
| Manhã | Dashboard: pedidos `paid` a preparar, encomendas `new` a orçar, estoque baixo |
| Pedido pago | Separar → `preparing` → embalar → informar rastreio → `shipped` |
| Encomenda nova | Ler especificação → pedir esclarecimentos no chat → orçamento (material + horas + margem) |
| Produção | Atualizar `in_production` / `ready`; cobrar saldo |
| Marketing | Criar evento/oferta, publicar/despublicar, destacar produtos |

## 5. Estados vazios, erros e feedback (UX)
- Carrinho com item sem estoque → aviso inline e botão "ajustar".
- Falha de pagamento → pedido continua `pending_payment` até expirar; botão "tentar outro método".
- Offline → leitura em cache (Firestore persistence); escrita sensível mostra "sem conexão".
- Todas as telas tratam `loading / empty / error / data` (tipo `AsyncValue` do Riverpod).
