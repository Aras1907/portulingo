# Portulingo server

Small private backend for accounts, progress sync and the weekly league.
Dart + shelf + SQLite. API contract: see the app repo (`/v1/...`).

## What it stores
- Users: email, display name, avatar, PBKDF2 password hash (never the password).
- Sessions: SHA-256 of the session token only (the token itself is never stored).
- Progress: the JSON blob the app syncs (max 256 KB per user).
- League: weekly XP per user and tier/result. Other users only ever see display name, avatar and weekly XP; never emails.

## Security design
- PBKDF2-HMAC-SHA256, 310,000 iterations, 16-byte salt per user; algorithm, iterations and salt are stored per user so parameters can be raised later. Hashing runs in a separate isolate. Constant-time comparison.
- 32-byte random session tokens, 30-day sliding expiry; logout revokes; changing the password revokes all sessions; deleting the account cascades to everything.
- Login gives the same 401 for unknown email and wrong password, and hashes a dummy password for similar timing.
- Rate limits (in memory, reset on restart): auth endpoints 10/min per IP, 5 failed logins per email per 15 min (also applied to password re-checks), 120/min per token. 429 with `Retry-After`.
- `X-Forwarded-For` is trusted only with `TRUST_PROXY=1` (set in compose; the API is not published, only Caddy is).
- Strict validation, 300 KB body limit, JSON content-type required, parameterised SQL only, generic 500s, no secrets in logs, no CORS, `nosniff` and `no-store` headers.
- SQLite in WAL mode, foreign keys on, schema versioned with `PRAGMA user_version`.

## Run locally
```
dart pub get
dart run bin/server.dart          # PORT=8080 DB_PATH=./data/portulingo.db HOST=0.0.0.0
dart test
```
Env: `PORT`, `DB_PATH`, `HOST` (bind `127.0.0.1` when running behind a proxy on the same host), `TRUST_PROXY=1`.

## Deploy on a VPS
Point a DNS A/AAAA record for your domain at the VPS and open ports 80/443, then:
```
cd server
echo "DOMAIN=api.example.com" > .env
podman compose up -d --build     # or: docker compose up -d --build
curl https://api.example.com/v1/health
```
Caddy obtains and renews the TLS certificate automatically. The DB lives in the `db` volume.

## Backups
```
# run on the host (the image has no sqlite3 CLI)
sqlite3 /path/to/volume/portulingo.db ".backup '/backups/portulingo-$(date +%F).db'"
```
Find the volume path with `podman volume inspect server_db`. `.backup` is safe while the server runs.

## Point the app at it
```
flutter run --dart-define=API_URL=https://api.example.com
```

## Known limits
Rate limits are per process (single instance only). Weekly XP is derived from client-reported totals, capped at 3000 per sync; it is a sanity limit, not strong anti-cheat.
