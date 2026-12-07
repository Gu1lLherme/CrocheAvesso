# Crochê Avesso

Site de marketing + loja virtual + painel admin. Flutter · Dart · Firebase · Mercado Pago (Pix) · hospedagem Vercel. Tudo é PWA.

Repositório: https://github.com/Gu1lLherme/CrocheAvesso (formato SHA-1; o antigo `AvessoCroche` era SHA-256 e a Vercel não o clona).

## URLs (um domínio só)
| URL | O que é |
|---|---|
| `/` | Home (HTML + CSS + JS) |
| `/loja` e demais rotas da loja | App Flutter |
| `/admin` | Painel de gestão (login com papel `staff`/`admin`) |

## Estrutura
```
apps/
  site/   Home estática (PWA). Design tokens em css/tokens.css
  app/    Flutter: loja, conta do cliente, painel admin (Clean Architecture)
docs/     requisitos, fluxos, arquitetura, schema, design system, setup
scripts/  build/Vercel, servidor local, scripts do Firebase
vercel.json · firebase.json · firestore.rules · firestore.indexes.json · storage.rules
```

## Documentação
1. [Requisitos e regras de usuário](docs/01-requisitos.md)
2. [Fluxos de venda e páginas](docs/02-fluxos-e-paginas.md)
3. [Arquitetura e Clean Code](docs/03-arquitetura.md)
4. [Schema Firestore](docs/04-schema-firestore.md)
5. [Design System](docs/05-design-system.md)
6. [**Firebase, Vercel e Mercado Pago: o que fazer**](docs/06-firebase-setup.md)

## Rodando
```powershell
# Home (só o site)
npx http-server apps/site -p 5000 -c-1

# App Flutter (após flutterfire configure, ver docs/06)
cd apps/app
flutter pub get
flutter run -d chrome --web-port 5001
flutter analyze; flutter test

# Tudo junto, como na Vercel
./scripts/build-web.ps1
node scripts/serve-dist.mjs 5002
```
