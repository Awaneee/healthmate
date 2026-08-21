import WebSocket from 'ws';
import type { DeviceMsg, DeviceRegistration, ObjectivePacketEnvelope, RawSensorPacket } from '../types';
import type { SessionService } from './session';
import type { StorageService } from './storage';

export class DeviceService {
  private sessionSvc: SessionService;
  private storageSvc: StorageService;

  // Connected ESP32 socket and its metadata.
  private deviceSocket: WebSocket | null = null;
  private deviceId: string | null = null;
  private bootId: string | null = null;

  // Flutter live-stream subscribers keyed by session_id.
  private liveClients = new Map<string, Set<WebSocket>>();

  // Per-session ingestion counters.
  acceptedPackets  = 0;
  sequenceGaps     = 0;
  invalidPackets   = 0;
  duplicatePackets = 0;
  private lastSeq  = -1;
  private lastBootId: string | null = null;
  private lastEpochId: string | null = null;

  constructor(sessionSvc: SessionService, storageSvc: StorageService) {
    this.sessionSvc = sessionSvc;
    this.storageSvc = storageSvc;
  }

  get deviceConnected(): boolean { return this.deviceSocket !== null; }
  get configuredDeviceId(): string { return process.env.OBJECTIVE_DEVICE_ID ?? 'ESP32-0C2202BF1388'; }
  get liveConnectedClients(): number {
    let n = 0;
    for (const s of this.liveClients.values()) n += s.size;
    return n;
  }

  // ─── Device (ESP32) WebSocket ──────────────────────────────────────

  handleDeviceConnect(ws: WebSocket): void {
    if (this.deviceSocket) {
      console.log('[device] Replacing existing device connection');
      this.deviceSocket.close();
    }
    this.deviceSocket = ws;
    console.log('[device] ESP32 WebSocket connected');

    ws.on('message', (data) => this._onDeviceMessage(ws, data));
    ws.on('close', () => this._onDeviceClose());
    ws.on('error', (e) => console.error('[device] ws error:', e.message));
  }

  private _onDeviceMessage(ws: WebSocket, data: WebSocket.RawData): void {
    let msg: DeviceMsg;
    try {
      msg = JSON.parse(data.toString()) as DeviceMsg;
    } catch {
      this.invalidPackets++;
      return;
    }

    if (msg.type === 'register') {
      this._handleRegister(msg as DeviceRegistration);
      return;
    }

    if (msg.type === 'packet') {
      if (!this.deviceId || !this.bootId) {
        // Device skipped registration — reject.
        this.invalidPackets++;
        return;
      }
      this._handlePacket(msg.epoch_id, msg.packet);
      return;
    }

    this.invalidPackets++;
  }

  private _handleRegister(msg: DeviceRegistration): void {
    this.deviceId = msg.device_id;
    this.bootId   = msg.boot_id;
    console.log(`[device] Registered device=${msg.device_id} boot=${msg.boot_id}`);

    // If the device_id matches the active session, transition to LIVE.
    const session = this.sessionSvc.active;
    if (session && session.device_id === msg.device_id) {
      this.sessionSvc.transitionToLive();
    }
  }

  private _handlePacket(epochId: string, raw: RawSensorPacket): void {
    const session = this.sessionSvc.active;
    if (!session || session.device_id !== this.deviceId) {
      // No active session for this device — drop silently.
      return;
    }

    // Sequence / boot / epoch gap detection.
    const bootChanged  = this.lastBootId  !== null && this.bootId   !== this.lastBootId;
    const epochChanged = this.lastEpochId !== null && epochId       !== this.lastEpochId;
    const seqGap       = this.lastSeq     >= 0     && raw.seq       >  this.lastSeq + 1;
    const isDuplicate  = this.lastSeq     >= 0     && raw.seq       <= this.lastSeq;

    if (isDuplicate) {
      this.duplicatePackets++;
      return;
    }

    let sequenceStatus: 'first' | 'normal' | 'gap' = 'normal';
    let gapBefore = 0;

    if (this.lastSeq < 0) {
      sequenceStatus = 'first';
    } else if (bootChanged || epochChanged || seqGap) {
      sequenceStatus = 'gap';
      gapBefore = seqGap ? raw.seq - this.lastSeq - 1 : 0;
      this.sequenceGaps++;
    }

    this.lastSeq     = raw.seq;
    this.lastBootId  = this.bootId;
    this.lastEpochId = epochId;
    this.acceptedPackets++;

    if (session.status === 'WAITING') {
      this.sessionSvc.transitionToLive();
    }

    const receivedAtMs = Date.now();
    const plotT0Ms = receivedAtMs - (raw.t0_us / 1000);

    const envelope: ObjectivePacketEnvelope = {
      type: 'packet',
      packet: {
        device_id:       this.deviceId!,
        boot_id:         this.bootId!,
        session_id:      session.session_id,
        received_at_ms:  receivedAtMs,
        sequence_status: sequenceStatus,
        gap_before:      gapBefore,
        epoch_id:        epochId,
        plot_t0_ms:      plotT0Ms,
        raw_packet:      raw,
      },
    };

    // Persist to SQLite.
    this.storageSvc.persistPacket({
      session_id:      session.session_id,
      device_id:       this.deviceId!,
      boot_id:         this.bootId!,
      epoch_id:        epochId,
      seq:             raw.seq,
      received_at_ms:  receivedAtMs,
      sequence_status: sequenceStatus,
      gap_before:      gapBefore,
      plot_t0_ms:      plotT0Ms,
      raw,
    });

    // Broadcast to Flutter live clients for this session.
    this._broadcast(session.session_id, JSON.stringify(envelope));
  }

  private _onDeviceClose(): void {
    console.log('[device] ESP32 disconnected');
    this.deviceSocket = null;
    this.lastSeq      = -1;
    this.lastBootId   = null;
    this.lastEpochId  = null;
    this.sessionSvc.transitionToDisconnected();
  }

  resetIngestionCounters(): void {
    this.acceptedPackets  = 0;
    this.sequenceGaps     = 0;
    this.invalidPackets   = 0;
    this.duplicatePackets = 0;
    this.lastSeq          = -1;
    this.lastBootId       = null;
    this.lastEpochId      = null;
  }

  // ─── Flutter live-stream WebSocket ────────────────────────────────

  handleLiveConnect(ws: WebSocket, sessionId: string): void {
    if (!this.liveClients.has(sessionId)) {
      this.liveClients.set(sessionId, new Set());
    }
    this.liveClients.get(sessionId)!.add(ws);
    console.log(`[live] Flutter client connected for session ${sessionId.substring(0, 8)}`);

    ws.on('close', () => {
      this.liveClients.get(sessionId)?.delete(ws);
      if (this.liveClients.get(sessionId)?.size === 0) {
        this.liveClients.delete(sessionId);
      }
    });
    ws.on('error', (e) => console.error('[live] ws error:', e.message));
  }

  private _broadcast(sessionId: string, msg: string): void {
    const clients = this.liveClients.get(sessionId);
    if (!clients || clients.size === 0) return;
    for (const ws of clients) {
      if (ws.readyState === WebSocket.OPEN) {
        ws.send(msg);
      }
    }
  }
}
