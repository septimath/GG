# EarthWalk Hosted Relay

A small WebSocket relay intended for friend sessions, not persistent matchmaking. One room Durable Object and one short-lived admission gate use Cloudflare's SQLite-backed namespaces; the application does not write game state, names, accounts, or room records to persistent storage. The authoritative room roster and connection ownership come from the relay, not client JSON. The game itself still verifies aircraft proximity locally.

The browser uses only WSS on the public GitHub Pages build. No driver, account, TURN, local server or installation for players. Even if guests are behind restricted NAT, they connect independently to the same hosted relay. A network blocking WebSockets entirely can still prevent play. The P2P fallback remains if `EW_HOSTED_RELAY` is unset; a packaged LAN server takes precedence when used.

## Endpoint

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
