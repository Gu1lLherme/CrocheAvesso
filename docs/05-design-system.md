# 05 · Design System Avesso

Aplica-se ao **site** (`apps/site`, HTML/CSS/JS) e ao **app** (`apps/app`, Flutter). Ambos são PWAs.
Fonte dos tokens: [`apps/site/css/tokens.css`](../apps/site/css/tokens.css) ⇄ [`apps/app/lib/app/design/tokens.dart`](../apps/app/lib/app/design/tokens.dart). **Mudou um, mude o outro.**
Referência viva: abra `apps/site/styleguide.html`.

## 1. Princípios
1. **Artesanal, não rústico**: calor do fio e do linho, com layout limpo e muito respiro.
2. **A peça é a estrela**: fotos grandes, UI neutra, cor da marca só em ações e destaques.
3. **Um caminho claro**: um CTA primário por tela (Loja ou Encomendar).
4. **Acessível por padrão**: contraste AA, alvos ≥ 48px, foco visível, `prefers-reduced-motion`.

## 2. Marca
Logotipo: mandala de crochê (terracota, mostarda, azul, verde-petróleo, oliva) com "Avesso" em fio cru, sobre linho cinza.
- Use o logo circular (`icons/icon-512.png`) em cabeçalho (48px) e ícones; o arquivo completo (`assets/logo-original.jpg`) só no hero.
- Área de respiro mínima: 1/4 do diâmetro. Não aplicar sobre fundo colorido saturado.
- Ícones PWA: `any` (192/512) e `maskable` (logo a 75% sobre linho, zona segura).

## 3. Cores
| Token | Hex | Uso |
|---|---|---|
| `terracotta-600` | `#A64B33` | **Primária**: CTAs, links, foco de seleção. Branco sobre ela: 5,7:1 |
| `terracotta-700` | `#8A3D28` | hover/pressed |
| `terracotta-100` | `#F3DCD3` | fundo de seleção, hover secundário |
| `mustard-500` | `#D9A32B` | **Destaque**: ofertas, passos. Sempre com texto escuro, nunca texto mostarda |
| `mustard-100` | `#F8EBC6` | selo de oferta, brilho do hero |
| `teal-600` / `-100` | `#1F6F6B` / `#D3E8E6` | **Secundária**: sucesso, pago, confirmado |
| `navy-600` / `-100` | `#2F5F8F` / `#D8E4F0` | eventos, informação, anel de foco |
| `olive-600` | `#6B8A4E` | ilustrações, categorias |
| `linen-50…300` | `#FBF8F2 #F4EEE2 #E8DFCD #CDCCC7` | fundos, superfícies alternadas, bordas |
| `ink-900 / 700` | `#2B2118 / #52443A` | texto / texto secundário |
| `danger` | `#B3261E` | erro, cancelado |

Regras: texto corrido sempre `ink-900` ou `ink-700` sobre `linen`/branco. Cor nunca é o único sinal (acompanhe de texto/ícone).
Status → cor: pagamento pendente `mustard`, pago `teal`, enviado `navy`, cancelado/expirado `danger`.

## 4. Tipografia
- **Títulos**: Fraunces 600 (serifada, calorosa). **Corpo/UI**: Nunito Sans 400/600/700.
- Escala (site): 13 · 15 · 16 · 20 · fluida 24–32 · 32–48 · 40–68 px; corpo `line-height 1.6`, títulos `1.15`.
- Flutter: `displayX/headlineX` = Fraunces, resto = Nunito Sans. **Pendência**: empacotar as fontes em `apps/app/assets/fonts` e declarar no `pubspec.yaml`; hoje caem no fallback. No site, auto-hospedar para funcionar offline.

## 5. Espaçamento, forma, elevação
- Grade de 4px: `4 8 12 16 24 32 48 72`. Container máx. 1120px, margens laterais 16px.
- Raios: 8 (campos) · 14 (cartões) · 24 (imagens grandes) · pílula (botões, chips, selos).
- Sombras: `shadow-1` (cartões), `shadow-2` (hero/modais). Bordas `linen-200` de 1px preferidas a sombra forte.
- Movimento: 180ms `cubic-bezier(.2,.7,.2,1)`; zerado com `prefers-reduced-motion`.

## 6. Componentes
| Componente | Variantes | Notas |
|---|---|---|
| Botão | primário (preenchido), secundário (contorno), destaque (mostarda), desabilitado | pílula, altura 48 |
| Campo | texto, select, textarea, erro, dica | rótulo sempre visível; erro com `role="alert"` |
| Chip de seleção | fio, cor (com amostra), textura | seleção = borda e fundo terracota |
| Cartão de produto | normal, oferta | imagem 4:3, nome, preço (`s` para preço antigo), selo |
| Selo | oferta, evento, pago | |
| Cabeçalho | site: logo + nav + CTA Loja; app: `AppBar` + `NavigationBar` | sticky, fundo linho translúcido |
| Linha de evento | data em bloco azul + título + local | |
| Linha do tempo | pedido/encomenda: ponto + status + data | app (a implementar) |
| Estados | carregando (esqueleto), vazio (ilustração + CTA), erro (mensagem + tentar de novo) | obrigatórios em toda lista |

## 7. Telas (wireframes em texto)

### Site · Home (`/`)
```
[logo Avesso]            Ofertas Eventos Encomendas [Loja]
Hero: título serifado + lead + [Ver a loja][Fazer encomenda]   | logo grande
Ofertas: grade de cartões (selo Oferta, preço antigo riscado)
Eventos: lista com data | título | local
Como funciona: 4 passos numerados
Encomenda: texto à esquerda | formulário curto → "Continuar no app"
Sobre · Rodapé (WhatsApp, Instagram)
```
Mobile: coluna única, logo acima do título, nav reduzida (some Ofertas/Eventos).

### App · navegação
- **Cliente (mobile)**: barra inferior `Início · Loja · Encomendas · Pedidos · Conta`; carrinho no `AppBar`.
- **Cliente (desktop ≥ 900px)**: `AppBar` com links + carrinho.
- **Admin**: `NavigationRail` lateral (Dashboard, Pedidos, Encomendas, Produtos, Personalização, Conteúdo, Config, Usuários), itens por papel.

### App · telas principais
| Tela | Estrutura |
|---|---|
| Catálogo `/loja` | busca + chips de categoria + ordenação; grade 2 col (mobile) / 4 (desktop); scroll paginado |
| Produto `/loja/:slug` | galeria; nome, preço, estoque; descrição e medidas; [Adicionar ao carrinho] (primário) e [Personalizar] (secundário se `customizable`) |
| Carrinho | lista com quantidade, subtotal, aviso de estoque; barra fixa com total e [Finalizar] |
| Checkout | passos: Endereço → Entrega → Pagamento; resumo lateral/recolhível; [Pagar com Pix] / [Cartão] |
| Pix | QR Code grande, botão "Copiar código", contador de expiração, status que muda sozinho para ✅ Pago |
| Nova encomenda | formulário em seções: Peça, Fio, Cores, Tamanho, Textura, Referências, Prazo/Orçamento; rascunho recebido do site é pré-preenchido |
| Encomenda (detalhe) | cabeçalho de status, especificação, cartão de orçamento (valor, prazo, sinal, validade, [Aceitar][Recusar]), chat |
| Meus pedidos | lista com selo de status; detalhe com linha do tempo e rastreio |
| Admin · Dashboard | cartões de indicadores + listas "pagos a preparar", "encomendas a orçar", "estoque baixo" |
| Admin · listas | tabela com filtros por status (desktop), cartões (mobile); detalhe com ações por transição válida |
| Admin · Produto | formulário com upload de imagens, preço, estoque, flags destaque/ativo/personalizável |

## 8. PWA
| Item | Site | App |
|---|---|---|
| Manifest | `manifest.webmanifest` (`theme #A64B33`, bg `#FBF8F2`) | `web/manifest.json` idem |
| Service worker | `sw.js`: rede primeiro, cache como fallback offline | gerado pelo Flutter (`flutter build web`) |
| Instalação | ícones 192/512 + maskable | idem |
| Hospedagem | Firebase Hosting target `site` | target `app` (build com `--base-href /`) |

Site e app ficam em origens distintas (ex.: `avesso.com.br` e `app.avesso.com.br`). A ligação é `CONFIG.APP_URL` em `apps/site/js/config.js`. O rascunho da encomenda usa `localStorage` e **não atravessa origens**: ao integrar, passar por parâmetro de URL curto ou salvar no Firestore após login (decidir na etapa de implementação).

## 9. Acessibilidade (checklist)
Contraste AA verificado para primária/branco e texto/linho · foco visível (anel azul 3px) · alvos ≥ 48px · `lang="pt-BR"` · link "ir para o conteúdo" · formulários com rótulo e erro anunciado · imagens com `alt` · `prefers-reduced-motion`.
