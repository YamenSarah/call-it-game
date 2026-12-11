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
    name: 'leagues',
    sql: `
      CREATE TABLE leagues (
        id uuid PRIMARY KEY,
        code text NOT NULL UNIQUE,
        name text NOT NULL,
        owner_id uuid NOT NULL REFERENCES players (id) ON DELETE CASCADE,
        created_at timestamptz NOT NULL DEFAULT now()
      );

      CREATE TABLE league_members (
        league_id uuid NOT NULL REFERENCES leagues (id) ON DELETE CASCADE,
        player_id uuid NOT NULL REFERENCES players (id) ON DELETE CASCADE,
        display_name text NOT NULL,
        joined_at timestamptz NOT NULL DEFAULT now(),
        PRIMARY KEY (league_id, player_id)
      );

      CREATE INDEX league_members_player ON league_members (player_id);
    `,
  },
  {
    id: 3,
    name: 'flipped cards on plays',
    sql: `ALTER TABLE plays ADD COLUMN cards text[] NOT NULL DEFAULT '{}';`,
  },
  {
    id: 4,
    name: 'player avatar',
    sql: `ALTER TABLE players ADD COLUMN avatar text;`,
  },
];
