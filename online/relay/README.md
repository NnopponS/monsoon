# Local native WebSocket test fixture

The published MONSOON Web game uses the host player's browser with PeerJS/WebRTC. There is no hosted MONSOON relay or Cloudflare Worker. This loopback-only adapter is solely for native Godot regression tests. Run `npm ci` and `npm start` here (Node 22+).

## JSON text protocol

1. Connect to `/ws`. Within 15 seconds, send `{"type":"create","name":"Host"}` or `{"type":"join","code":"ABC234","name":"Guest"}`.
2. Receive `welcome` (own `id`, room `code`, `host` player ID, `players`), then `room` (host ID, all player `{id,name}` records, boolean `started`). Other members receive the updated roster.
3. Only the host sends `{"type":"start"}`. Everyone receives `start`, then an updated roster. Later joins are rejected.
4. Players send world-space `pose` with numeric `x,y,z,yaw`. Peers receive the same values and server-assigned `id`. Send ~10–20 poses/second; redundant updates above 31 Hz are dropped.
5. Guests send `{"type":"intent","action":"ring_bell","data":{}}`. The host receives that request with trusted source player ID. The host must validate the allowlist, scene, distance and cooldown before applying it. Host sends `{"type":"state","snapshot":{...}}` for all guests. Unknown actions are never executed by the relay.
6. Use `error.code` for localized UI. `host_left` terminates the room; re-create a room and share the new code. In-game reconnect/resume is **not** implied by a surviving local save.

