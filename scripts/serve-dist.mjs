// Servidor local que imita a Vercel: arquivos estáticos de dist/ + rewrites do vercel.json.
//   node scripts/serve-dist.mjs [porta]
import { createServer } from 'node:http';
import { readFileSync, existsSync, statSync } from 'node:fs';
import { extname, join, normalize } from 'node:path';

const port = Number(process.argv[2] ?? 5000);
const root = 'dist';
const { rewrites = [] } = JSON.parse(readFileSync('vercel.json', 'utf8'));
const rules = rewrites.map((r) => ({ re: new RegExp(`^${r.source}$`), dest: r.destination }));

const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.css': 'text/css',
  '.json': 'application/json', '.webmanifest': 'application/manifest+json', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.wasm': 'application/wasm', '.otf': 'font/otf', '.ttf': 'font/ttf',
};

const isFile = (p) => existsSync(p) && statSync(p).isFile();

createServer((req, res) => {
  const path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  let file = normalize(join(root, path === '/' ? 'index.html' : path));
  if (!file.startsWith(root)) { res.writeHead(403).end(); return; }
  if (!isFile(file)) {
    const rule = rules.find((r) => r.re.test(path));
    file = rule ? join(root, rule.dest) : '';
  }
  if (!file || !isFile(file)) {
    // Igual à Vercel: 404.html da raiz para rotas desconhecidas.
    const page = join(root, '404.html');
    res.writeHead(404, { 'content-type': 'text/html; charset=utf-8' }).end(isFile(page) ? readFileSync(page) : '404');
    return;
  }
  res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream', 'cache-control': 'no-cache' });
  res.end(readFileSync(file));
}).listen(port, () => console.log(`http://localhost:${port}  (dist/ com rewrites do vercel.json)`));
