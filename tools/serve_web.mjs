import { createServer } from 'node:http';
import { readFile, stat } from 'node:fs/promises';
import { join, extname, normalize } from 'node:path';

const ROOT = process.argv[2];
const PORT = Number(process.argv[3] || 3000);
const MIME = {
  '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8',
  '.mjs':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8',
  '.json':'application/json; charset=utf-8', '.wasm':'application/wasm',
  '.png':'image/png', '.jpg':'image/jpeg', '.jpeg':'image/jpeg', '.gif':'image/gif',
  '.svg':'image/svg+xml', '.ico':'image/x-icon', '.webp':'image/webp',
  '.ttf':'font/ttf', '.otf':'font/otf', '.woff':'font/woff', '.woff2':'font/woff2',
  '.txt':'text/plain; charset=utf-8', '.xml':'application/xml', '.map':'application/json',
  '.mp4':'video/mp4', '.webm':'video/webm', '.mp3':'audio/mpeg',
};

async function tryFile(p) {
  try { const s = await stat(p); return s.isFile() ? p : null; } catch { return null; }
}

createServer(async (req, res) => {
  try {
    let urlPath = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    if (urlPath.endsWith('/')) urlPath += 'index.html';
    if (urlPath.includes('..')) { res.writeHead(400); res.end('Bad path'); return; }
    let filePath = join(ROOT, normalize(urlPath));
    let found = await tryFile(filePath);
    // SPA fallback for client-side routes (no file extension)
    if (!found && !extname(urlPath)) found = await tryFile(join(ROOT, 'index.html'));
    if (!found) { res.writeHead(404); res.end('Not found'); return; }
    const body = await readFile(found);
    res.writeHead(200, {
      'Content-Type': MIME[extname(found).toLowerCase()] || 'application/octet-stream',
      'Cache-Control': 'no-cache',
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Embedder-Policy': 'credentialless',
    });
    res.end(body);
  } catch (e) { res.writeHead(500); res.end(String(e)); }
}).listen(PORT, '127.0.0.1', () => console.log('serving ' + ROOT + ' at http://localhost:' + PORT));
