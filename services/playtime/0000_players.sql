CREATE TABLE players (
  name_key TEXT PRIMARY KEY,
  nick TEXT NOT NULL,
  played_ms INTEGER NOT NULL DEFAULT 0,
  last_ms INTEGER NOT NULL,
  session TEXT NOT NULL
);
--> statement-breakpoint
CREATE INDEX player_time ON players(played_ms DESC, name_key);
