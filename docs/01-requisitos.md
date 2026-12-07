# 01 · Requisitos e regras de usuário

Produto: site de marketing + loja virtual + painel admin da **Crochê Avesso**.
Foco: decoração e presentes em crochê para consumidor final, com **encomendas personalizadas** (tipo de fio, cor, tamanho, textura).
Stack: Flutter (Web + Android/iOS) · Dart · Firebase (Auth, Firestore, Storage, Functions, Hosting) · Mercado Pago (Pix + cartão).

## 1. Perfis e permissões

| Perfil | Como é obtido | Pode |
|---|---|---|
| **Visitante** | sem login | ver Home, eventos, ofertas, catálogo, detalhe do produto; montar carrinho local; enviar pedido personalizado só após login/cadastro |
| **Cliente** (`customer`) | cadastro (e-mail/senha ou Google) | tudo do visitante + checkout, pagar, ver/cancelar seus pedidos, enviar e acompanhar encomendas, aceitar/recusar orçamento, conversar na encomenda, gerir endereços |
| **Atendente** (`staff`) | criado por admin (custom claim) | ver/atualizar status de pedidos e encomendas, enviar orçamento, responder mensagens, ajustar estoque. **Não** altera preços, conteúdo do site, configurações nem usuários |
| **Administrador** (`admin`) | primeiro usuário via script + promoção por outro admin | tudo: produtos, preços, categorias, opções de personalização, eventos, ofertas, conteúdo da home, configurações da loja, frete, usuários/papéis, reembolsos |

Regras de papel:
- O papel vive em **custom claim** `role` (`customer` | `staff` | `admin`) + espelho em `users/{uid}.role` (somente leitura para o cliente). Só Cloud Functions alteram claims.
- Cliente nunca escreve em `role`, `orders`, `payments`, `stock`.
- Pelo menos 1 admin deve existir; a função de rebaixar bloqueia o último admin.

## 2. Requisitos funcionais

### Página inicial / Marketing (endpoint 1)
- RF-01 Exibir hero, sobre a marca, redes sociais e WhatsApp (conteúdo editável).
- RF-02 Listar **eventos** futuros (feiras, oficinas) com data, local e imagem.
- RF-03 Listar **ofertas** vigentes (banner + produtos em promoção, com início/fim).
- RF-04 Formulário de **encomenda personalizada** (exige login; visitante é levado ao login e volta ao formulário com os dados preservados).

### Loja virtual (endpoint 2)
- RF-10 Catálogo com busca, filtro por categoria/preço, ordenação, paginação por cursor.
- RF-11 Detalhe do produto: galeria, descrição, medidas, material, estoque, botão "Personalizar este produto" quando `customizable`.
- RF-12 Carrinho persistente (local para visitante, Firestore para logado; merge no login).
- RF-13 Checkout: endereço, frete, resumo, pagamento (Pix ou cartão via Mercado Pago).
- RF-14 Pix: QR Code + copia-e-cola, expiração 30 min (configurável), confirmação em tempo real por webhook → tela atualiza sozinha.
- RF-15 Meus pedidos: lista, detalhe, linha do tempo de status, código de rastreio, cancelar enquanto `pending_payment`.
- RF-16 **Encomenda personalizada**: especificação (tipo de peça, fio, cores, tamanho, textura, descrição, fotos de referência, prazo desejado, orçamento) → orçamento do atelier → aceite → pagamento (sinal + restante) → produção → entrega.
- RF-17 Mensagens por encomenda (cliente ↔ atendente) com anexos de imagem.
- RF-18 E-mail/notificação em: pedido criado, pagamento confirmado, orçamento enviado, enviado, entregue.

### Painel de gestão (endpoint 3)
- RF-30 Dashboard: vendas do período, pedidos por status, encomendas aguardando orçamento, estoque baixo.
- RF-31 CRUD de produtos, categorias, imagens, estoque, destaque, ativo/inativo.
- RF-32 CRUD de opções de personalização (fios, cores, tamanhos, texturas) com acréscimo de preço opcional.
- RF-33 Gestão de pedidos: filtrar, mudar status (máquina de estados), inserir rastreio, cancelar/reembolsar (admin).
- RF-34 Gestão de encomendas: fila, enviar/revisar orçamento, chat, converter em pedido.
- RF-35 Editar conteúdo da home: hero, eventos, ofertas, textos, contatos.
- RF-36 Configurações da loja: frete (faixas/fixo/retirada), frete grátis acima de X, validade do Pix, dados do atelier.
- RF-37 Usuários e papéis (admin).
- RF-38 Log de auditoria das ações administrativas.

## 3. Regras de negócio

**Preço e dinheiro**
- RN-01 Valores sempre em **centavos (int)**, moeda BRL. Nunca `double`.
- RN-02 Preço é **recalculado no servidor** na criação do pedido; o cliente nunca envia total. Pedido guarda *snapshot* de nome, preço e imagem do item.

**Estoque**
- RN-03 Estoque é reservado (decrementado em transação) ao criar o pedido; liberado se o pedido expirar/cancelar. Pedido `pending_payment` expira junto com o Pix (job agendado a cada 5 min).
- RN-04 Produto com `trackStock=false` (feito sob demanda) não bloqueia por estoque; usa `leadTimeDays`.
- RN-05 Não é possível finalizar com item inativo ou sem estoque; o carrinho avisa e ajusta.

**Pedido (máquina de estados)**
```
pending_payment → paid → preparing → shipped → delivered
        │           └──→ refunded
        └→ cancelled / expired
(retirada: preparing → ready_for_pickup → delivered)
```
- RN-06 Só o servidor (webhook do Mercado Pago) move `pending_payment → paid`. Webhook é idempotente e valida a assinatura.
- RN-07 Cliente cancela só em `pending_payment`; após `paid`, apenas atendente/admin (reembolso só admin).
- RN-08 Cada transição grava um evento em `orders/{id}/events` (quem, quando, de→para).

**Encomenda personalizada**
```
new → in_review → quoted → accepted → in_production → ready → shipped → delivered
                     │         │
                     │         └→ (pagamento do sinal confirma) 
                     ├→ declined_by_customer
                     ├→ expired (orçamento vencido)
                     └→ rejected_by_shop (inviável)   ;  qualquer → cancelled
```
- RN-09 Orçamento tem valor, prazo estimado (dias), % de sinal (padrão 50%) e validade (padrão 7 dias).
- RN-10 Ao aceitar, é criado 1 pedido (`type=custom`) com 2 pagamentos: **sinal** (libera produção) e **saldo** (antes do envio).
- RN-11 Alterações de especificação após `quoted` invalidam o orçamento (volta a `in_review`).
- RN-12 Política de arrependimento: produtos de estoque seguem o direito de arrependimento de 7 dias (CDC art. 49). Para peças personalizadas, a loja pretende restringir a devolução sem defeito — **a validade dessa restrição deve ser confirmada com advogado/contador antes de publicar os termos**; o fluxo exibe e registra o aceite dos termos no orçamento.

**Conta e dados (LGPD)**
- RN-13 CPF só é solicitado no checkout (exigido pelo Mercado Pago para Pix) e guardado em `users/{uid}/private`; nunca exibido em listagens.
- RN-14 Usuário pode exportar/excluir a conta; pedidos são anonimizados (obrigação fiscal), não apagados.
- RN-15 Consentimento de cookies/termos registrado com versão e data.

## 4. Requisitos não funcionais
- RNF-01 Responsivo (web mobile-first), acessível (contraste AA, semântica, tamanho de toque ≥ 48dp).
- RNF-02 Web com SEO básico para Home/Catálogo (meta tags, `sitemap`, URLs com `slug`); avaliar renderização HTML do Flutter Web.
- RNF-03 Segredos do Mercado Pago **somente** em Cloud Functions (Secret Manager). Nada de chave privada no app.
- RNF-04 Firestore Rules como última barreira; toda escrita sensível via Functions callable.
- RNF-05 Testes: domínio e casos de uso ≥ 80% de cobertura; regras do Firestore testadas com emulador.
- RNF-06 Custos: leituras paginadas, índices declarados, imagens redimensionadas (extensão Resize Images).
- RNF-07 Observabilidade: Crashlytics + logs estruturados nas Functions.
- RNF-08 Ambientes: `dev` e `prod` (projetos Firebase separados, flavors/`--dart-define`).

## 5. Fora do MVP (backlog)
Cupons, avaliações de produto, lista de desejos, cálculo automático de frete (Melhor Envio/Correios), nota fiscal, assinatura de clube, multi-idioma, app nativo publicado nas lojas.
