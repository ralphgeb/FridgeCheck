-- Lamlim stats: one row per event from the game. `day` and `at` are the server's (UTC); `ct` is the phone's clock.
CREATE TABLE IF NOT EXISTS events (
  day TEXT NOT NULL, at INTEGER NOT NULL, ct INTEGER,
  name TEXT NOT NULL, uid TEXT NOT NULL, sid TEXT,
  level INTEGER, num REAL, str TEXT,
  ver TEXT, build TEXT, lang TEXT, region TEXT, device TEXT, os TEXT,
  test INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS events_day ON events (day, name);
CREATE INDEX IF NOT EXISTS events_uid ON events (uid, day);
CREATE INDEX IF NOT EXISTS events_level ON events (level, name);
