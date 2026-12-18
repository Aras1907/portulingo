import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

const _migrations = <String>[
  '''
CREATE TABLE users (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  display_name TEXT NOT NULL,
  avatar TEXT NOT NULL,
  created_at TEXT NOT NULL,
  pw_algo TEXT NOT NULL,
  pw_iter INTEGER NOT NULL,
  pw_salt BLOB NOT NULL,
  pw_hash BLOB NOT NULL,
  tier INTEGER NOT NULL DEFAULT 0,
  last_total_xp INTEGER,
  last_week TEXT,
  last_tier INTEGER,
  last_rank INTEGER,
  last_change TEXT
);
CREATE TABLE sessions (
  token_hash TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);
CREATE INDEX sessions_user ON sessions(user_id);
CREATE TABLE progress (
  user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  data TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE TABLE league_xp (
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  week TEXT NOT NULL,
  xp INTEGER NOT NULL,
  PRIMARY KEY (user_id, week)
);
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
''',
];

Database openDb(String path) {
  if (path != ':memory:') {
    Directory(File(path).parent.path).createSync(recursive: true);
  }
  final db = sqlite3.open(path);
  db.execute('PRAGMA foreign_keys = ON');
  db.execute('PRAGMA journal_mode = WAL');
  db.execute('PRAGMA busy_timeout = 5000');
  var v = db.select('PRAGMA user_version').first.values.first as int;
  while (v < _migrations.length) {
    db.execute('BEGIN');
    db.execute(_migrations[v]);
    v++;
    db.execute('PRAGMA user_version = $v');
    db.execute('COMMIT');
  }
  return db;
}
