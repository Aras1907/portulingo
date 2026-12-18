# Portulingo server

Small private backend for accounts, progress sync and the weekly league.
Dart + shelf + SQLite. API contract: see the app repo (`/v1/...`).

## What it stores
- Users: email, display name, avatar, optional PBKDF2 password hash (never the password). Social accounts have no password until they set one.
- Identities: (provider, subject) pairs for Google/Apple sign-in, linked to a user.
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

## Social sign-in
`POST /v1/auth/google` and `/v1/auth/apple` verify the provider's RS256 ID token on the server (JWKS cached per `Cache-Control`, refetched once for an unknown `kid`; `alg` must be RS256; `iss`, `aud`, `exp` checked). Signing in with a verified email that already belongs to a password account links the identity, **clears that password and revokes its sessions** (stops pre-registration takeover; the owner can set a new password). Tokens without a verified email are rejected. A provider is enabled only when all its env vars are set; `GET /v1/auth/providers` tells the app which buttons to show.

Env: `GOOGLE_CLIENT_ID` (web client id), `GOOGLE_EXTRA_AUDIENCES` (comma separated, e.g. the Android client id), `APPLE_SERVICE_ID`, `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY` (.p8 PEM), `PUBLIC_URL` (e.g. `https://portulingo-api.fly.dev`).

## Run locally
```
dart pub get
dart run bin/server.dart          # PORT=8080 DB_PATH=./data/portulingo.db HOST=0.0.0.0
dart test
```
Env: `PORT`, `DB_PATH`, `HOST` (bind `127.0.0.1` when running behind a proxy on the same host), `TRUST_PROXY=1`.

## Deploy on Fly.io
Needs `flyctl` and a Fly account (`fly auth login`). From `server/`:
```
fly launch --no-deploy --copy-config      # keeps fly.toml; rename the app if "portulingo-api" is taken
fly volumes create portulingo_data --region mad --size 1
fly secrets set GOOGLE_CLIENT_ID=<web-client-id>.apps.googleusercontent.com \
    GOOGLE_EXTRA_AUDIENCES=<android-client-id>.apps.googleusercontent.com \
    PUBLIC_URL=https://<your-app>.fly.dev
fly deploy
curl https://<your-app>.fly.dev/v1/health
```
`fly.toml` runs one always-on machine (`auto_stop_machines = "off"`, `min_machines_running = 1`) because the rate limiter is in memory and weeks are processed lazily. Keep it at one machine, and one volume. Fly sets `FLY_APP_NAME`, so the server then takes the client IP from `Fly-Client-IP` and ignores `X-Forwarded-For`.

Fresh Fly volumes are root-owned, so the image starts `docker-entrypoint.sh` as root, which only runs `chown app /data` and then `exec`s the server through `setpriv` as the unprivileged `app` user.

### Google Cloud Console
1. Create a project, then APIs & Services > OAuth consent screen (External; add your test users while unpublished).
2. Credentials > Create credentials > OAuth client ID > **Web application**. This is `GOOGLE_CLIENT_ID`; the app passes it as `serverClientId` so Google issues ID tokens with this audience.
3. Create another OAuth client ID of type **Android**: package name `pt.portulingo.portulingo`, SHA-1 of your signing key (`keytool -list -v -keystore <keystore>`; the debug key is `~/.android/debug.keystore`, alias `androiddebugkey`, password `android`). Add one per signing key (debug, release, Play App Signing). Google Sign-In on Android needs this client to exist; the ID token's audience is still the Web client id. Adding the Android id to `GOOGLE_EXTRA_AUDIENCES` is harmless.

### Apple (later, needs the paid Developer Program)
1. Identifiers > App ID with Sign in with Apple enabled (team id = `APPLE_TEAM_ID`).
2. Identifiers > Services ID (this is `APPLE_SERVICE_ID`), enable Sign in with Apple, add your domain and the return URL `PUBLIC_URL/v1/auth/apple/callback`.
3. Keys > create a key with Sign in with Apple; download the `.p8` once. Key id = `APPLE_KEY_ID`.
```
fly secrets set APPLE_SERVICE_ID=... APPLE_TEAM_ID=... APPLE_KEY_ID=... APPLE_PRIVATE_KEY="$(cat AuthKey_XXXX.p8)"
```
The server only verifies identity tokens (public keys), so the key is stored for later use but not read yet. `/v1/auth/apple/callback` turns Apple's `form_post` into the `intent://` redirect the Android `sign_in_with_apple` flow expects.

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
On Fly: `fly volumes snapshots list` (daily snapshots are automatic, 5-day retention), or take a consistent copy yourself:
```
fly ssh console -C "sqlite3 /data/portulingo.db \".backup '/data/backup.db'\""
fly ssh sftp get /data/backup.db ./portulingo-$(date +%F).db
fly ssh console -C "rm /data/backup.db"
```
On a VPS:
```
# the image includes the sqlite3 CLI too (podman exec ...), or run on the host
sqlite3 /path/to/volume/portulingo.db ".backup '/backups/portulingo-$(date +%F).db'"
```
Find the volume path with `podman volume inspect server_db`. `.backup` is safe while the server runs.

## Point the app at it
```
flutter run --dart-define=API_URL=https://api.example.com
```

## Known limits
Rate limits are per process (single instance only). The JWKS refetch on an unknown `kid` has no cooldown beyond the per-IP auth limit. Weekly XP is derived from client-reported totals, capped at 3000 per sync; it is a sanity limit, not strong anti-cheat.
