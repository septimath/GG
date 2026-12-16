"""Exercise the public wire in real Chromium against local workerd, never production."""
import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from time import monotonic

from playwright.sync_api import sync_playwright

PORT = int(os.environ.get("EW_RELAY_PORT", "43921"))
HTTP = f"http://127.0.0.1:{PORT}"
WS = f"ws://127.0.0.1:{PORT}/online"
ROOMS = [f"otradnoye-{n}" for n in (1, 2, 3)]


class Fixture(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(b"<!doctype html><title>Local OTRADES relay fixture</title>")

    def log_message(self, *_):
        pass


def until(page, predicate, timeout=8):
    end = monotonic() + timeout
    while monotonic() < end:
        value = predicate()
        if value:
            return value
        page.wait_for_timeout(60)
    raise AssertionError("condition timed out")


def message(page, type_, where=lambda _: True, timeout=8):
    def match():
        frames = page.evaluate("window.framesReceived || []")
        for m in frames:
            if m.get("type") == type_ and where(m):
                return m
        return None
    return until(page, match, timeout)


def status(page, phase):
    return message(page, "status", lambda m: m["phase"] == phase)


def send(page, type_, **fields):
    page.evaluate("frame => socket.send(JSON.stringify(frame))", {"type": type_, **fields})


def start(page, room, nick, prev=None):
    query = f"?action=public&v=1&server={room}" + (f"&resume={prev['id']}" if prev else "")
    hello = {"type": "hello", "nick": nick, **({"resume": prev["resume"]} if prev else {})}
    page.evaluate("""([url,hello]) => {
      window.framesReceived=[];
      const ws=new WebSocket(url);
      window.socket=ws;
      ws.onopen=()=>ws.send(JSON.stringify(hello));
      ws.onmessage=e=>{if(window.socket===ws) framesReceived.push(JSON.parse(e.data))};
    }""", [WS + query, hello])


def directory(page):
    return page.evaluate("url=>fetch(url+'/servers').then(r=>r.json())", HTTP)["servers"]


def active_admin(page, expected_id, timeout=8):
    return message(page, "roster", lambda m: any(p["id"] == expected_id and p["admin"] for p in m["players"]), timeout)


server = ThreadingHTTPServer(("127.0.0.1", 0), Fixture)
Thread(target=server.serve_forever, daemon=True).start()
origin = f"http://127.0.0.1:{server.server_port}/"
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.environ.get("BROWSER_BIN") or None)

    def client():
        page = browser.new_context().new_page()
        page.goto(origin)
        return page

    a, b, c, late = (client() for _ in range(4))
    empty = directory(a)
    assert [s["id"] for s in empty] == ROOMS
    assert all(s["count"] == 0 and s["players"] == [] and s["available"] and s["capacity"] == 10 for s in empty)
    for room in ROOMS:
        assert a.evaluate("url=>fetch(url).then(r=>r.ok)", f"{HTTP}/servers/{room}/ping")
    assert [s["count"] for s in directory(a)] == [0, 0, 0]

    start(a, ROOMS[0], "Админ")
    leader = status(a, "connected")
    assert leader["public"] and leader["admin"] and leader["code"] == ROOMS[0]
    base = message(a, "world")
    assert base["settings"] == {"weather": 1, "hour": 16, "light": 0, "season": 1, "snow": 0,
                                "traffic": 2, "people": 2, "cars": True, "aircraft": True}
    start(b, ROOMS[0], "Водитель")
    guest = status(b, "connected")
    assert not guest["admin"]
    assert active_admin(b, leader["id"])["players"][0]["nick"] == "Админ"
    start(c, ROOMS[1], "Отдельный")
    isolated = status(c, "connected")
    assert isolated["admin"] and message(c, "world")["settings"] == base["settings"]
    assert [s["count"] for s in directory(a)] == [2, 1, 0]
    assert directory(a)[0]["players"][0] == {"nick": "Админ", "admin": True, "reconnecting": False}

    send(b, "world_set", settings={"weather": 2})
    assert "администратор" in message(b, "world_error")["message"]
    send(a, "world_set", settings={"bogus": 1})
    assert "Недопустимая" in message(a, "world_error")["message"]
    a.wait_for_timeout(230)
    send(a, "world_set", settings={"weather": 3, "season": 4, "snow": 1, "light": 1, "hour": 13,
                                    "traffic": 1, "people": 4, "cars": False, "aircraft": True})
    updated = message(b, "world", lambda m: m["revision"] > base["revision"])
    assert updated["settings"]["weather"] == 3 and updated["settings"]["cars"] is False
    assert abs(updated["clockAt"] - updated["serverTime"]) < 250
    assert not c.evaluate("framesReceived.some(m=>m.type==='world' && m.settings.weather===3)")
    a.wait_for_timeout(250)
    send(a, "world_set", settings={"weather": 4})
    still = message(b, "world", lambda m: m["revision"] > updated["revision"])
    assert still["clockAt"] == updated["clockAt"] and still["serverTime"] > updated["serverTime"]

    start(late, ROOMS[0], "Поздний")
    late_status = status(late, "connected")
    newer = message(late, "world")
    assert newer["revision"] == still["revision"] and newer["clockAt"] == still["clockAt"]

    # Unplanned loss retains identity and role; a reconnect must prove its identity in hello.
    a.evaluate("socket.close(4000)")
    message(b, "peer_leave", lambda m: m["id"] == leader["id"])
    until(b, lambda: directory(b)[0]["players"][0]["reconnecting"])
    start(a, ROOMS[0], "Не меняет ник", leader)
    resumed = status(a, "connected")
    assert resumed["id"] == leader["id"] and resumed["resume"] != leader["resume"] and resumed["admin"]
    assert message(a, "world")["settings"] == still["settings"]
    assert sum(p["nick"] == "Админ" for p in directory(b)[0]["players"]) == 1

    send(a, "leave")
    new_roster = active_admin(late, guest["id"])
    assert len(new_roster["players"]) == 2 and not any(p["id"] == leader["id"] for p in new_roster["players"])
    send(b, "world_set", settings={"traffic": 3})
    message(late, "world", lambda m: m["settings"]["traffic"] == 3)

    # Check automatic expiry hand-over without extra directory polling.
    b.evaluate("socket.close(4000)")
    message(late, "peer_leave", lambda m: m["id"] == guest["id"])
    active_admin(late, late_status["id"], timeout=21)
    assert directory(late)[0]["count"] == 1
    start(b, ROOMS[0], "Просроченный", guest)
    assert "истёк" in status(b, "error")["message"]
    assert directory(late)[0]["count"] == 1

    # Eight clients fill slots 2–9, two race for the final seat.
    more = [client() for _ in range(10)]
    for i, page in enumerate(more[:8]):
        start(page, ROOMS[0], f"Игрок {i}")
        status(page, "connected")
    start(more[8], ROOMS[0], "Последний А")
    start(more[9], ROOMS[0], "Последний Б")
    finalists = [message(p, "status") for p in more[8:]]
    assert sorted(m["phase"] for m in finalists) == ["connected", "error"]
    assert "10/10" in next(m["message"] for m in finalists if m["phase"] == "error")
    assert [s["count"] for s in directory(c)] == [10, 1, 0]

    # Verify empty world resets after the final explicit leave; use room two.
    send(c, "world_set", settings={"season": 4})
    changed = message(c, "world", lambda m: m["settings"]["season"] == 4)
    send(c, "leave")
    until(c, lambda: directory(c)[1]["count"] == 0)
    start(c, ROOMS[1], "Новый")
    assert status(c, "connected")["admin"]
    fresh = message(c, "world")
    assert fresh["settings"] == base["settings"] and fresh["revision"] > changed["revision"]
    browser.close()
server.shutdown()
print("OTRADES PUBLIC WORKER BROWSER OK: directory, per-room RTT routes, roles, world, resume, alarm, isolation, race, reset")
