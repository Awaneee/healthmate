import { v4 as uuid } from 'uuid';
import type { Session } from '../types';
import type { StorageService } from './storage';

export class SessionService {
  private storage: StorageService;
  private _active: Session | null = null;

  constructor(storage: StorageService) {
    this.storage = storage;
    // Recover any previously active session from DB.
    const rows = this.storage.getSessions();
    const live = rows.find(s =>
      s.status === 'WAITING' || s.status === 'LIVE' || s.status === 'DISCONNECTED'
    );
    if (live) this._active = live;
  }

  get active(): Session | null { return this._active; }

  start(deviceId: string): Session {
    if (this._active && this._active.status !== 'COMPLETED') {
      throw new Error('A session is already active');
    }
    const now = Date.now();
    const s: Session = {
      session_id:      uuid(),
      device_id:       deviceId,
      status:          'WAITING',
      created_at_ms:   now,
      updated_at_ms:   now,
      completed_at_ms: null,
    };
    this.storage.upsertSession(s);
    this._active = s;
    return s;
  }

  transitionToLive(): void {
    if (!this._active) return;
    this._update({ status: 'LIVE' });
  }

  transitionToDisconnected(): void {
    if (!this._active || this._active.status === 'COMPLETED') return;
    this._update({ status: 'DISCONNECTED' });
  }

  stop(sessionId: string): Session {
    if (!this._active || this._active.session_id !== sessionId) {
      throw new Error('Session not found or not active');
    }
    this._update({ status: 'COMPLETED', completed_at_ms: Date.now() });
    const finished = this._active!;
    this._active = null;
    return finished;
  }

  all(): Session[] {
    return this.storage.getSessions();
  }

  private _update(patch: Partial<Session>): void {
    const now = Date.now();
    this._active = { ...this._active!, ...patch, updated_at_ms: now };
    this.storage.upsertSession(this._active);
  }
}
