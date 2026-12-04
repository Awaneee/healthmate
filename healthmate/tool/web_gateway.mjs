// Same-origin gateway for running HealthMate as a web app.
//
// Browsers won't let Flutter web attach the Better Auth cookie to a
// cross-origin request, so this serves build/web and proxies every backend
// under one origin:
//   /api/objective/*, /ws/*  -> objective (ESP32) backend   (default :8080)
//   /langgraph/*             -> LangGraph chatbot server    (default :2024)
//   /api/*                   -> AUD subjective backend      (default :3000)
//   everything else          -> build/web (SPA fallback to index.html)
//
// Usage: node tool/web_gateway.mjs   (env: GATEWAY_PORT, AUD_URL, OBJECTIVE_URL, LANGGRAPH_URL)

import http from 'node:http';
import net from 'node:net';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const PORT = Number(process.env.GATEWAY_PORT ?? 5050);
const AUD = new URL(process.env.AUD_URL ?? 'http://127.0.0.1:3000');
const OBJECTIVE = new URL(process.env.OBJECTIVE_URL ?? 'http://127.0.0.1:8080');
const LANGGRAPH = new URL(process.env.LANGGRAPH_URL ?? 'http://127.0.0.1:2024');
// Must match the AUD backend's APP_BASE_URL (its only trusted auth origin).
const AUD_PUBLIC = new URL(process.env.AUD_PUBLIC_URL ?? 'http://localhost:3000');
const WEB_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'build', 'web');

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json',
  '.css': 'text/css',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.wasm': 'application/wasm',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff2': 'font/woff2',
  '.frag': 'application/octet-stream',
  '.bin': 'application/octet-stream',
};

function pickUpstream(pathname) {
  if (pathname.startsWith('/api/objective') || pathname.startsWith('/ws/')) {
    return { target: OBJECTIVE, rewrite: (p) => p };
  }
  if (pathname.startsWith('/langgraph/') || pathname === '/langgraph') {
    return { target: LANGGRAPH, rewrite: (p) => p.slice('/langgraph'.length) || '/' };
  }
  if (pathname.startsWith('/api/')) {
    // Better Auth validates Origin against APP_BASE_URL, so present the
    // request as coming from the backend's own origin.
    return { target: AUD, rewrite: (p) => p, origin: AUD_PUBLIC.origin, host: AUD_PUBLIC.host };
  }
  return null;
}

function proxy(req, res, upstream) {
  const url = new URL(req.url, 'http://gateway');
  const headers = { ...req.headers, host: upstream.host ?? upstream.target.host };
  if (upstream.origin && headers.origin) headers.origin = upstream.origin;
  delete headers.referer;

  const upstreamReq = http.request(
    {
      hostname: upstream.target.hostname,
      port: upstream.target.port,
      method: req.method,
      path: upstream.rewrite(url.pathname) + url.search,
      headers,
    },
    (upstreamRes) => {
      res.writeHead(upstreamRes.statusCode ?? 502, upstreamRes.headers);
      upstreamRes.pipe(res);
    },
  );
  upstreamReq.on('error', (err) => {
    if (!res.headersSent) {
      res.writeHead(502, { 'content-type': 'application/json' });
    }
    res.end(JSON.stringify({ error: 'upstream_unavailable', upstream: upstream.target.origin, detail: err.code }));
  });
  req.pipe(upstreamReq);
}

function serveStatic(req, res) {
  const url = new URL(req.url, 'http://gateway');
  let filePath = path.join(WEB_ROOT, decodeURIComponent(url.pathname));
  if (!filePath.startsWith(WEB_ROOT)) {
    res.writeHead(403).end();
    return;
  }
  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    filePath = path.join(WEB_ROOT, 'index.html');
  }
  const ext = path.extname(filePath);
  res.writeHead(200, {
    'content-type': MIME[ext] ?? 'application/octet-stream',
    'cache-control': ext === '.html' ? 'no-cache' : 'public, max-age=60',
  });
  fs.createReadStream(filePath).pipe(res);
}

const server = http.createServer((req, res) => {
  const { pathname } = new URL(req.url, 'http://gateway');
  const upstream = pickUpstream(pathname);
  if (upstream) proxy(req, res, upstream);
  else serveStatic(req, res);
});

// WebSocket passthrough for the live sensor stream.
server.on('upgrade', (req, socket, head) => {
  const { pathname } = new URL(req.url, 'http://gateway');
  const upstream = pickUpstream(pathname);
  if (!upstream) {
    socket.destroy();
    return;
  }
  const upstreamSocket = net.connect(Number(upstream.target.port), upstream.target.hostname, () => {
    const lines = [`${req.method} ${req.url} HTTP/${req.httpVersion}`];
    for (let i = 0; i < req.rawHeaders.length; i += 2) {
      const name = req.rawHeaders[i];
      const value = name.toLowerCase() === 'host' ? upstream.target.host : req.rawHeaders[i + 1];
      lines.push(`${name}: ${value}`);
    }
    upstreamSocket.write(lines.join('\r\n') + '\r\n\r\n');
    if (head?.length) upstreamSocket.write(head);
    upstreamSocket.pipe(socket);
    socket.pipe(upstreamSocket);
  });
  upstreamSocket.on('error', () => socket.destroy());
  socket.on('error', () => upstreamSocket.destroy());
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`[gateway] HealthMate web app at http://localhost:${PORT}`);
  console.log(`[gateway] AUD ${AUD.origin} | objective ${OBJECTIVE.origin} | langgraph ${LANGGRAPH.origin}`);
});
