# Crochê Avesso

Site de marketing + loja virtual + painel admin. Flutter · Dart · Firebase · Mercado Pago (Pix). Ambos os front-ends são PWA.

## Estrutura
```
apps/
  site/   Home em HTML + CSS + JS puro (PWA). Design tokens em css/tokens.css
  app/    Flutter (loja, conta do cliente, painel admin) — Clean Architecture
docs/     requisitos, fluxos, arquitetura, schema, design system
firebase.json · firestore.rules · firestore.indexes.json · storage.rules
```

## Documentação (`docs/`)
1. [Requisitos e regras de usuário](docs/01-requisitos.md)
2. [Fluxos de venda e páginas](docs/02-fluxos-e-paginas.md)
3. [Arquitetura e Clean Code](docs/03-arquitetura.md)
4. [Schema Firestore](docs/04-schema-firestore.md)
5. [Design System](docs/05-design-system.md)

## Rodando
Site (qualquer servidor estático):
```powershell
npx http-server apps/site -p 5000 -c-1
```
App:
```powershell
cd apps/app
flutter pub get
flutterfire configure --project=<id-dev>   # gera lib/firebase_options.dart (hoje é placeholder)
flutter run -d chrome --web-port 5001
flutter analyze; flutter test
```
Deploy: `firebase target:apply hosting site <site-id>` e `app <app-id>`, depois `flutter build web` em `apps/app` e `firebase deploy`.
