// Servidor estático local para testes/auditoria. Escuta só em 127.0.0.1,
// bloqueia path traversal e envia os cabeçalhos de segurança esperados em produção.
import http from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const PORT = Number(process.env.PORT || 4173);
const HOST = process.env.HOST || '127.0.0.1';
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.css': 'text/css', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp',
  '.ico': 'image/x-icon', '.json': 'application/json', '.webmanifest': 'application/manifest+json', '.txt': 'text/plain' };
// Apenas arquivos públicos podem ser servidos.
const PUBLIC_EXT = new Set(Object.keys(TYPES));
const BLOCKED = /(^|\/)(\.|node_modules\/|scripts\/|tests\/|reports\/|package(-lock)?\.json$)/;

export const SECURITY_HEADERS = {
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'Permissions-Policy': 'camera=(self), microphone=(self), geolocation=(), payment=()',
  'Cross-Origin-Opener-Policy': 'same-origin',
  'Cache-Control': 'no-store',
};

export function createServer() {
  return http.createServer(async (req, res) => {
    try {
      if (req.method !== 'GET' && req.method !== 'HEAD') { res.writeHead(405, { ...SECURITY_HEADERS, 'Content-Type': 'text/plain; charset=utf-8', Allow: 'GET, HEAD' }).end('Method not allowed'); return; }
      const url = new URL(req.url, 'http://localhost');
      let rel = decodeURIComponent(url.pathname).replace(/^\/+/, '') || 'index.html';
      const abs = path.resolve(ROOT, rel);
      rel = path.relative(ROOT, abs);
      if (rel.startsWith('..') || path.isAbsolute(rel) || BLOCKED.test(rel.split(path.sep).join('/')) || !PUBLIC_EXT.has(path.extname(abs))) {
        res.writeHead(404, { ...SECURITY_HEADERS, 'Content-Type': 'text/plain; charset=utf-8' }).end('Not found'); return;
      }
      const body = await readFile(abs);
      res.writeHead(200, { ...SECURITY_HEADERS, 'Content-Type': TYPES[path.extname(abs)] });
      res.end(req.method === 'HEAD' ? undefined : body);
    } catch {
      res.writeHead(404, { ...SECURITY_HEADERS, 'Content-Type': 'text/plain; charset=utf-8' }).end('Not found');
    }
  });
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  createServer().listen(PORT, HOST, () => console.log(`Servindo ${ROOT} em http://${HOST}:${PORT}`));
}
