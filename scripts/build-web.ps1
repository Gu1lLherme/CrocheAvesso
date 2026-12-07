# Gera dist/ localmente (mesmo resultado do build da Vercel).
$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot\..\apps\app"
flutter pub get
flutter build web --release --base-href / --pwa-strategy=none
Pop-Location
node "$PSScriptRoot\assemble-dist.mjs"
Write-Host "dist/ pronto. Teste local: npx vercel dev  (ou implante com: vercel deploy)"
