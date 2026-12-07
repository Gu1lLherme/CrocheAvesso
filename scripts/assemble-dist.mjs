// Monta dist/ para a Vercel: site estático na raiz + build do Flutter ao lado.
//   /            -> apps/site/index.html  (home)
//   /loja, /admin, ... -> app.html (index.html do Flutter, via rewrites do vercel.json)
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const dist = 'dist';
const flutterBuild = join('apps', 'app', 'build', 'web');

if (!existsSync(flutterBuild)) {
  console.error(`Build do Flutter não encontrado em ${flutterBuild}. Rode "flutter build web" antes.`);
  process.exit(1);
}

rmSync(dist, { recursive: true, force: true });
mkdirSync(dist, { recursive: true });

cpSync(join('apps', 'site'), dist, { recursive: true });

const skip = new Set(['index.html', 'icons']); // não sobrescrever a home nem os ícones do site
cpSync(flutterBuild, dist, {
  recursive: true,
  filter: (src) => {
    const rel = src.slice(flutterBuild.length + 1);
    return !skip.has(rel);
  },
});
// app.html = index.html do Flutter + modulepreload do SDK do Firebase (carrega em paralelo ao main.dart.js
// em vez de só depois dele). A versão do SDK vem do pacote firebase_core_web; se não achar, só omite.
let appHtml = readFileSync(join(flutterBuild, 'index.html'), 'utf8');
appHtml = appHtml.replace('<!--FIREBASE_PRELOAD-->', firebasePreloadTags());
writeFileSync(join(dist, 'app.html'), appHtml);
cpSync(join('apps', 'app', 'web', 'icons'), join(dist, 'icons'), { recursive: true });

console.log('dist/ pronto.');

function firebasePreloadTags() {
  try {
    const cfgPath = resolve('apps', 'app', '.dart_tool', 'package_config.json');
    const cfg = JSON.parse(readFileSync(cfgPath, 'utf8'));
    const pkg = cfg.packages.find((p) => p.name === 'firebase_core_web');
    const dir = fileURLToPath(new URL(pkg.rootUri.endsWith('/') ? pkg.rootUri : pkg.rootUri + '/', pathToFileURL(cfgPath)));
    const srcDir = join(dir, 'lib', 'src');
    const file = readdirSync(srcDir).find((f) => f.includes('firebase_sdk_version'));
    const version = /(\d+\.\d+\.\d+)/.exec(readFileSync(join(srcDir, file), 'utf8'))?.[1];
    if (!version) return '';
    const base = `https://www.gstatic.com/firebasejs/${version}`;
    return ['app', 'auth', 'firestore-pipelines', 'functions', 'storage']
      .map((m) => `<link rel="modulepreload" href="${base}/firebase-${m}.js" crossorigin>`)
      .join(String.fromCharCode(10) + "  ");
  } catch (e) {
    console.warn('Sem preload do Firebase:', e.message);
    return '';
  }
}
