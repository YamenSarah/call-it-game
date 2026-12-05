import { randomUUID } from 'node:crypto';
import pg from 'pg';
import type { CardType } from '../cases/caseSchema.js';
import { migrations } from './migrations.js';
import type { NewPlay, PlayRecord, Store } from './store.js';

/** Any number; only needs to be the same for every server process. */
const MIGRATION_LOCK = 4_242_001;

const playColumns = `
  id, player_id, case_id, to_char(play_date, 'YYYY-MM-DD') AS play_date, started_at,
  wrong, near_misses, finished_at, solved, flipped, score, label, cards, version`;

interface PlayRow {
  id: string;
  player_id: string;
  case_id: string;
  play_date: string;
  started_at: Date;
  wrong: number;
  near_misses: number;
  finished_at: Date | null;
  solved: boolean | null;
  flipped: number | null;
  score: number | null;
  label: string | null;
  cards: string[];
  version: number;
}

function toPlay(row: PlayRow): PlayRecord {
  return {
    id: row.id,
    playerId: row.player_id,
    caseId: row.case_id,
    date: row.play_date,
    startedAt: row.started_at,
    wrong: row.wrong,
    nearMisses: row.near_misses,
    finishedAt: row.finished_at,
    solved: row.solved,
    flipped: row.flipped,
    score: row.score,
    label: row.label,
    cards: row.cards as CardType[],
    version: row.version,
  };
}

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export class PostgresStore implements Store {
  private constructor(private readonly pool: pg.Pool) {}

  /** Connects and brings the schema up to date. */
  static async connect(connectionString: string): Promise<PostgresStore> {
    const pool = new pg.Pool({ connectionString, max: 10 });
    // An idle client losing its connection (a Postgres restart) emits 'error';
    // without a listener Node would crash the whole process. The pool drops
    // the client and the next query opens a new one.
    pool.on('error', (error) => {
      console.error('Postgres pool error:', error.message);
    });
    const store = new PostgresStore(pool);
    try {
      await store.migrate();
    } catch (error) {
      await pool.end();
      throw error;
    }
    return store;
  }

  /** Applies pending migrations under an advisory lock, so two processes never race. */
  private async migrate(): Promise<void> {
    const client = await this.pool.connect();
    try {
      await client.query('SELECT pg_advisory_lock($1)', [MIGRATION_LOCK]);
      await client.query(`
        CREATE TABLE IF NOT EXISTS schema_migrations (
          id integer PRIMARY KEY,
          name text NOT NULL,
          applied_at timestamptz NOT NULL DEFAULT now()
        )`);
      const applied = await client.query<{ id: number }>('SELECT id FROM schema_migrations');
      const done = new Set(applied.rows.map((row) => row.id));
      for (const migration of migrations) {
        if (done.has(migration.id)) continue;
        await client.query('BEGIN');
        try {
          await client.query(migration.sql);
          await client.query('INSERT INTO schema_migrations (id, name) VALUES ($1, $2)', [
            migration.id,
            migration.name,
          ]);
          await client.query('COMMIT');
        } catch (error) {
          await client.query('ROLLBACK');
          throw error;
        }
      }
    } finally {
      await client.query('SELECT pg_advisory_unlock($1)', [MIGRATION_LOCK]).catch(() => undefined);
      client.release();
    }
  }

  async createPlayer(): Promise<string> {
    const id = randomUUID();
    await this.pool.query('INSERT INTO players (id) VALUES ($1)', [id]);
    return id;
  }

  async playerExists(id: string): Promise<boolean> {
    // A malformed id would make Postgres throw on the uuid cast.
    if (!uuidPattern.test(id)) return false;
    const result = await this.pool.query('SELECT 1 FROM players WHERE id = $1', [id]);
    return result.rowCount === 1;
  }

  async getPlay(id: string): Promise<PlayRecord | undefined> {
    if (!uuidPattern.test(id)) return undefined;
    const result = await this.pool.query<PlayRow>(
      `SELECT ${playColumns} FROM plays WHERE id = $1`,
      [id],
    );
    const row = result.rows[0];
    return row && toPlay(row);
  }

  async findPlay(playerId: string, date: string): Promise<PlayRecord | undefined> {
    const result = await this.pool.query<PlayRow>(
      `SELECT ${playColumns} FROM plays WHERE player_id = $1 AND play_date = $2`,
      [playerId, date],
    );
    const row = result.rows[0];
    return row && toPlay(row);
  }

  async createPlay(play: NewPlay): Promise<PlayRecord> {
    const inserted = await this.pool.query<PlayRow>(
      `INSERT INTO plays (id, player_id, case_id, play_date) VALUES ($1, $2, $3, $4)
       ON CONFLICT (player_id, play_date) DO NOTHING
       RETURNING ${playColumns}`,
      [play.id, play.playerId, play.caseId, play.date],
    );
    const row = inserted.rows[0];
    if (row) return toPlay(row);
    const existing = await this.findPlay(play.playerId, play.date);
    if (!existing) throw new Error('Play vanished after a conflicting insert');
    return existing;
  }

  async savePlay(play: PlayRecord): Promise<PlayRecord | undefined> {
    const result = await this.pool.query<PlayRow>(
      `UPDATE plays SET wrong = $3, near_misses = $4, finished_at = $5, solved = $6,
         flipped = $7, score = $8, label = $9, cards = $10, version = version + 1
       WHERE id = $1 AND version = $2
       RETURNING ${playColumns}`,
      [
        play.id,
        play.version,
        play.wrong,
        play.nearMisses,
        play.finishedAt,
        play.solved,
        play.flipped,
        play.score,
        play.label,
        play.cards,
      ],
    );
    const row = result.rows[0];
    return row && toPlay(row);
  }

  async latestPlayDate(playerId: string): Promise<string | undefined> {
    const result = await this.pool.query<{ latest: string | null }>(
      `SELECT to_char(max(play_date), 'YYYY-MM-DD') AS latest FROM plays WHERE player_id = $1`,
      [playerId],
    );
    return result.rows[0]?.latest ?? undefined;
  }

  async finishedPlays(playerId: string): Promise<PlayRecord[]> {
    const result = await this.pool.query<PlayRow>(
      `SELECT ${playColumns} FROM plays
       WHERE player_id = $1 AND finished_at IS NOT NULL
       ORDER BY play_date`,
      [playerId],
    );
    return result.rows.map(toPlay);
  }

  /** Test helper: empties every table. */
  async truncate(): Promise<void> {
    await this.pool.query('TRUNCATE plays, players');
  }

  async close(): Promise<void> {
    await this.pool.end();
  }
}
