import Database from 'better-sqlite3';
import path from 'path';
import fs from 'fs';
import type { Session, RawSensorPacket } from '../types';

const DATA_DIR = process.env.DATA_DIR ?? path.join(__dirname, '../../data');

export class StorageService {
  private db: Database.Database;
  healthy = true;
  degraded = false;
  persistedPackets = 0;

  constructor() {
    fs.mkdirSync(DATA_DIR, { recursive: true });
    const dbPath = path.join(DATA_DIR, 'objective.db');

    try {
      this.db = new Database(dbPath);
      this.db.pragma('journal_mode = WAL');
      this.db.pragma('synchronous = NORMAL');
      this._migrate();
    } catch (e) {
      console.error('[storage] SQLite init failed:', e);
      this.healthy = false;
      this.degraded = true;
      // Fallback: in-memory db so the rest of the server stays up.
      this.db = new Database(':memory:');
      this._migrate();
    }
  }

  private _migrate() {
    this.db.exec(`
      CREATE TABLE IF NOT EXISTS sessions (
        session_id      TEXT PRIMARY KEY,
        device_id       TEXT NOT NULL,
        status          TEXT NOT NULL,
        created_at_ms   INTEGER NOT NULL,
        updated_at_ms   INTEGER NOT NULL,
        completed_at_ms INTEGER
      );

      CREATE TABLE IF NOT EXISTS packets (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id      TEXT NOT NULL,
        device_id       TEXT NOT NULL,
        boot_id         TEXT NOT NULL,
        epoch_id        TEXT NOT NULL,
        seq             INTEGER NOT NULL,
        received_at_ms  INTEGER NOT NULL,
        sequence_status TEXT NOT NULL,
        gap_before      INTEGER NOT NULL DEFAULT 0,
        plot_t0_ms      REAL NOT NULL,
        raw_json        TEXT NOT NULL
      );
    `);

    this.persistedPackets = (this.db
      .prepare('SELECT COUNT(*) as n FROM packets')
      .get() as { n: number }).n;
  }

  // Sessions ──────────────────────────────────────────────────────────

  upsertSession(s: Session): void {
    this.db.prepare(`
      INSERT INTO sessions VALUES (@session_id, @device_id, @status, @created_at_ms, @updated_at_ms, @completed_at_ms)
      ON CONFLICT(session_id) DO UPDATE SET
        status = excluded.status,
        updated_at_ms = excluded.updated_at_ms,
        completed_at_ms = excluded.completed_at_ms
    `).run(s);
  }

  getSession(sessionId: string): Session | undefined {
    return this.db
      .prepare('SELECT * FROM sessions WHERE session_id = ?')
      .get(sessionId) as Session | undefined;
  }

  getSessions(): Session[] {
    return this.db
      .prepare('SELECT * FROM sessions ORDER BY created_at_ms DESC')
      .all() as Session[];
  }

  // Packets ───────────────────────────────────────────────────────────

  persistPacket(params: {
    session_id:      string;
    device_id:       string;
    boot_id:         string;
    epoch_id:        string;
    seq:             number;
    received_at_ms:  number;
    sequence_status: string;
    gap_before:      number;
    plot_t0_ms:      number;
    raw:             RawSensorPacket;
  }): void {
    try {
      this.db.prepare(`
        INSERT INTO packets
          (session_id, device_id, boot_id, epoch_id, seq, received_at_ms, sequence_status, gap_before, plot_t0_ms, raw_json)
        VALUES
          (@session_id, @device_id, @boot_id, @epoch_id, @seq, @received_at_ms, @sequence_status, @gap_before, @plot_t0_ms, @raw_json)
      `).run({ ...params, raw_json: JSON.stringify(params.raw) });
      this.persistedPackets++;
    } catch (e) {
      console.error('[storage] packet persist error:', e);
      this.degraded = true;
    }
  }
}
