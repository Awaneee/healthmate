import { Router, type Request, type Response } from 'express';
import type { SessionService } from '../services/session';
import type { DeviceService } from '../services/device';
import type { StorageService } from '../services/storage';

export function buildObjectiveRouter(
  sessionSvc: SessionService,
  deviceSvc:  DeviceService,
  storageSvc: StorageService,
): Router {
  const router = Router();

  // GET /api/objective/status
  router.get('/status', (_req: Request, res: Response) => {
    const session = sessionSvc.active;
    res.json({
      configured_device_id: deviceSvc.configuredDeviceId,
      device: {
        connected:         deviceSvc.deviceConnected,
        connected_clients: deviceSvc.deviceConnected ? 1 : 0,
      },
      session: session ?? null,
      ingestion: {
        accepted_packets:  deviceSvc.acceptedPackets,
        sequence_gaps:     deviceSvc.sequenceGaps,
        invalid_packets:   deviceSvc.invalidPackets,
        duplicate_packets: deviceSvc.duplicatePackets,
      },
      storage: {
        persisted_packets: storageSvc.persistedPackets,
        healthy:           storageSvc.healthy,
        degraded:          storageSvc.degraded,
      },
      live: {
        connected_clients: deviceSvc.liveConnectedClients,
      },
    });
  });

  // POST /api/objective/sessions  { device_id }
  router.post('/sessions', (req: Request, res: Response) => {
    const deviceId: string = req.body?.device_id ?? deviceSvc.configuredDeviceId;
    try {
      deviceSvc.resetIngestionCounters();
      const session = sessionSvc.start(deviceId);
      // If the ESP32 is already connected, flip to LIVE immediately.
      if (deviceSvc.deviceConnected) {
        sessionSvc.transitionToLive();
      }
      res.status(201).json(sessionSvc.active ?? session);
    } catch (e: unknown) {
      res.status(409).json({ error: (e as Error).message });
    }
  });

  // POST /api/objective/sessions/:sessionId/stop
  router.post('/sessions/:sessionId/stop', (req: Request, res: Response) => {
    try {
      const sid = Array.isArray(req.params.sessionId) ? req.params.sessionId[0] : req.params.sessionId;
      const stopped = sessionSvc.stop(sid);
      res.json(stopped);
    } catch (e: unknown) {
      res.status(404).json({ error: (e as Error).message });
    }
  });

  // GET /api/objective/sessions
  router.get('/sessions', (_req: Request, res: Response) => {
    res.json({ sessions: sessionSvc.all() });
  });

  return router;
}
