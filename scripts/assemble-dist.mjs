// Monta dist/ para a Vercel: site estático na raiz + build do Flutter ao lado.
//   /            -> apps/site/index.html  (home)
//   /loja, /admin, ... -> app.html (index.html do Flutter, via rewrites do vercel.json)
import { cpSync, existsSync, mkdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';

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
cpSync(join(flutterBuild, 'index.html'), join(dist, 'app.html'));
cpSync(join('apps', 'app', 'web', 'icons'), join(dist, 'icons'), { recursive: true });

console.log('dist/ pronto.');
