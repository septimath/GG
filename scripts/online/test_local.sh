#!/usr/bin/env bash
# Isolated loopback PeerServer + TURN for a deterministic WebRTC browser test.
# Dependencies, using a separate directory: npm install --prefix /tmp/ew-test peer@1.0.2 node-turn@0.0.6
set -eu
: "${EW_ONLINE_TEST_NODE_MODULES:?set EW_ONLINE_TEST_NODE_MODULES to the absolute temporary node_modules path}"
export PEER_PORT=${PEER_PORT:-43222} TURN_PORT=${TURN_PORT:-43478} EW_TEST_TURN=1
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
node "$EW_ONLINE_TEST_NODE_MODULES/peer/dist/bin/peerjs.js" --host 127.0.0.1 --port "$PEER_PORT" --path / &
peer_pid=$!
node - <<'JS' &
const Turn = require(process.env.EW_ONLINE_TEST_NODE_MODULES + "/node-turn");
const cfg = {listeningPort:Number(process.env.TURN_PORT), listeningIps:["127.0.0.1"], relayIps:["127.0.0.1"],
             minPort:Number(process.env.TURN_PORT)+6000,maxPort:Number(process.env.TURN_PORT)+6100,authMech:"long-term",credentials:{"ew-test":"local-only"}};
new Turn(cfg).start();
JS
turn_pid=$!
trap 'kill "$peer_pid" "$turn_pid" 2>/dev/null || true' EXIT
sleep 1
python "$here/test_bridge.py"
if [ "${EW_ONLINE_TEST_GAME:-0}" = 1 ]; then python "$here/test_integration.py"; fi
if [ "${EW_ONLINE_TEST_TWO_WORLDS:-0}" = 1 ]; then python "$here/test_game.py"; fi
