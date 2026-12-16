# EarthWalk Hosted Relay

A small WebSocket relay for private friend sessions and three public servers. Room Durable Objects and one short-lived admission gate use Cloudflare's SQLite-backed namespaces. The authoritative roster, connection ownership and public world configuration come from the relay, not client JSON. The game itself still verifies aircraft proximity locally. Public-room temporary state is documented below.

The browser uses only WSS on the public GitHub Pages build. No driver, account, TURN, local server or installation for players. Even if guests are behind restricted NAT, they connect independently to the same hosted relay. A network blocking WebSockets entirely can still prevent play. The P2P fallback remains if `EW_HOSTED_RELAY` is unset; a packaged LAN server takes precedence when used.

## Legacy private-room endpoints

- GET `/health` returns protocol/version and service availability. An OK health check is not a multiplayer gameplay test.
- GET `/online?v=1&action=create` or `/online?v=1&action=join&code=1234` upgrades to WebSocket. First packet: `{"type":"hello","nick":"Player"}`. No secrets in URLs.
- Subsequent events are `status`, `peer_join`, `peer_leave`, `snapshot` and `impact`. Browser consumers keep the existing `EarthWalkOnline` interface.
- Production Origin is exactly `https://septimath.github.io`. Loopback development origins are accepted only with `EW_ALLOW_DEV=1`. Origin filtering is not user authentication. The short room code is convenient but guessable, so only invite people you trust.
- At most six players and three hours per active room. Creator departure closes the room; a guest can automatically try up to twice to reconnect after a transient disconnect. Entry throttling is per address and global; the relay keys admission by a transient hash of the provider's connecting IP. The service receives temporary nicknames and state; only room occupants receive those packets.

WebSocket Hibernation and the SQLite migration are compatible with [Workers Free](https://developers.cloudflare.com/durable-objects/platform/pricing/), subject to the account's usage limits. Do not put a Cloudflare API token, TURN credential or other secret in the GitHub Pages build. Use the owner-managed deployment instructions; no key is required by players.

## Local verification

Prerequisites: Node, Chromium and Python Playwright. Use a temporary directory for optional dev dependencies.

```sh
npm install --prefix /tmp/ew-relay-test miniflare@5.20261208.1
EW_MINIFLARE_DIR=/tmp/ew-relay-test node services/relay/miniflare.mjs
# In another shell:
BROWSER_BIN=/path/to/chromium python services/relay/test_browser.py
```

For a Godot web build targeting the local relay: `EW_HOSTED_RELAY=ws://127.0.0.1:43921/online bash scripts/export.sh`. Serve the resulting site over loopback HTTP. A production build uses `wss://<worker-host>/online` instead. HTTPS Pages never attempts a plaintext remote WebSocket.

## Permanent public servers (Web)

- The same Worker exposes exactly three isolated public Durable Objects with fixed IDs `otradnoye-1`, `otradnoye-2`, `otradnoye-3` («Отрадное №1»…«Отрадное №3»). They exist logically even when empty or hibernating; the legacy four-digit room path is unchanged. Public sessions have no creator-dependent closure or three-hour limit.
- From the allowed Pages or loopback Origin, GET `/servers` returns `{ok:true,servers:[{id,name,available,capacity,count,players:[{nick,admin,reconnecting}]}]}`. A room with a network/DO failure uses `available:false,count:null`, never a fabricated empty roster. GET `/servers/<id>/ping` reaches the specific room without consuming a slot; measure request RTT from the browser. Both endpoints are non-cacheable. Directory lists show displayed names; no addresses, connection identifiers, or resume credentials are returned.
- Public WebSocket URL: `/online?v=1&action=public&server=<id>`; first frame `{"type":"hello","nick":"Player"}`. The normal `status` frame's connected event has `code` set to the public server ID, `public:true`, `admin` (and legacy-compatible `host`), and a private resume token. After an unplanned disconnect, reconnect within 15 s with `&resume=<prior player id>` and `{"type":"hello","nick":"Player","resume":"<prior private token>"}`. The token is rotated on success and never placed in the URL. Explicit `{"type":"leave"}` releases the slot and role immediately. A transiently reserved member occupies a slot and is marked reconnecting in the directory until expiry; in-game roster is connections only. Admissions cap at 10, including pending handshakes and reserved seats.
- The first authenticated player in an empty server is admin of that instance, not of the project. After explicit departure or grace-period expiry, the longest-connected remaining active player inherits the role. The `roster` frame lists `{id,nick,admin}` for every active player. The server never grants roles based on nicknames. While the prior admin is reconnecting, the role remains reserved. When the last active or reserved member leaves, the world resets to defaults; directory identity stays the same.
- Only an admin may send a partial `{"type":"world_set","settings":{...}}`. The server validates the complete patch and applies it atomically. Settings are existing numeric game indices (`weather` 0–5, `hour` 0–23, `light` 0–1, `season` 0–4, `snow` 0–3, `traffic` 0–4, `people` 0–7) and booleans `cars`, `aircraft` (permission to spawn personal transport). Errors use `world_error`. The authority covers room settings; it is not a new authoritative physics simulation. Local graphics, audio and input are never part of the shared state.
- A full `world` frame contains `settings`, monotonic `revision`, `clockAt` and `serverTime` (epoch milliseconds). With automatic time (`light=1`), evaluate `(settings.hour + (serverTime-clockAt)/30000) % 24` at receipt and advance locally; unrelated settings changes leave the anchor unchanged. An hour change starts a new anchor. Switching off automatic time freezes the clock at its current value, which can produce a fractional anchor hour even though the hour picker sends integer hours. New and resumed clients get a full snapshot; existing movement, collision and vehicle protocols remain intact.
- Public world settings and short disconnect reservations are written to the existing Room DO storage and cleared/reset after inactivity; active connection state uses WebSocket Hibernation attachments. No database/service or migration is added. Legacy room state is not persisted.

With the Miniflare launcher running locally, also run:

```sh
BROWSER_BIN=/path/to/chromium python services/relay/test_public.py
```

The public test exercises the actual local workerd wire from separate Chromium contexts, including the final-slot race. Run the legacy and public suites on fresh launchers (or separate ports) so they do not share the admission gate quota. It is not a production deployment or a test of the final Godot UI.
