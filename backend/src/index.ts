import http from 'http';
import express from 'express';
import WebSocket, { WebSocketServer } from 'ws';
import { StorageService } from './services/storage';
import { SessionService } from './services/session';
import { DeviceService } from './services/device';
import { buildObjectiveRouter } from './routes/objective';

const PORT = Number(process.env.PORT ?? 8080);

// ─── Services ─────────────────────────────────────────────────────────────────

const storageSvc = new StorageService();
const sessionSvc = new SessionService(storageSvc);
const deviceSvc  = new DeviceService(sessionSvc, storageSvc);

// ─── Express ──────────────────────────────────────────────────────────────────

const app = express();
app.use(express.json());

app.use('/api/objective', buildObjectiveRouter(sessionSvc, deviceSvc, storageSvc));

app.get('/health', (_req, res) => res.json({ ok: true }));

// ─── HTTP + WebSocket server ───────────────────────────────────────────────────

const server = http.createServer(app);

// Single WSS; we route by request path.
const wss = new WebSocketServer({ server });

wss.on('connection', (ws: WebSocket, req) => {
  const path = req.url ?? '';

  // ESP32 device connection: /ws/device
  if (path === '/ws/device') {
    deviceSvc.handleDeviceConnect(ws);
    return;
  }

  // Flutter live-stream: /ws/objective/live/:sessionId
  const liveMatch = path.match(/^\/ws\/objective\/live\/([^/]+)$/);
  if (liveMatch) {
    deviceSvc.handleLiveConnect(ws, liveMatch[1]);
    return;
  }

  console.warn('[ws] Unknown path:', path);
  ws.close(1008, 'Unknown path');
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`[server] Listening on port ${PORT}`);
  console.log(`[server] REST  → http://0.0.0.0:${PORT}/api/objective/status`);
  console.log(`[server] ESP32 → ws://0.0.0.0:${PORT}/ws/device`);
  console.log(`[server] Live  → ws://0.0.0.0:${PORT}/ws/objective/live/:sessionId`);
});
