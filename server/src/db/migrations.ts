/**
 * Schema changes, applied in order at startup. Never edit a migration that has
 * shipped; add a new one at the end.
 */
export const migrations: readonly { id: number; name: string; sql: string }[] = [
  {
    id: 1,
    name: 'players and plays',
    sql: `
      CREATE TABLE players (
        id uuid PRIMARY KEY,
        created_at timestamptz NOT NULL DEFAULT now()
      );

      CREATE TABLE plays (
        id uuid PRIMARY KEY,
        player_id uuid NOT NULL REFERENCES players (id) ON DELETE CASCADE,
        case_id text NOT NULL,
        play_date date NOT NULL,
        started_at timestamptz NOT NULL DEFAULT now(),
        wrong integer NOT NULL DEFAULT 0,
        near_misses integer NOT NULL DEFAULT 0,
        finished_at timestamptz,
        solved boolean,
        flipped integer,
        score integer,
        label text,
        version integer NOT NULL DEFAULT 1,
        UNIQUE (player_id, play_date)
      );
    `,
  },
  {
    id: 2,
    name: 'flipped cards on plays',
    sql: `ALTER TABLE plays ADD COLUMN cards text[] NOT NULL DEFAULT '{}';`,
  },
];
