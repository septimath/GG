"""Real Chromium clients talking to workerd (no PeerJS, STUN, or TURN)."""
import json
import os
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from time import monotonic
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from playwright.sync_api import sync_playwright

PORT=int(os.environ.get("EW_RELAY_PORT","43921"))
ORIGIN=f"http://127.0.0.1:{PORT}"
WS=f"ws://127.0.0.1:{PORT}/online"
ROOT=Path(__file__).resolve().parents[2]
ERRORS=[]

def collect(page, **fields):
    end=monotonic()+10
    seen=[]
    while monotonic()<end:
        seen.extend(page.evaluate("JSON.parse(EarthWalkOnline.drain())"))
        for e in seen:
            if all(e.get(k)==v for k,v in fields.items()):
                return e
        if any(e.get("phase")=="error" for e in seen):
            raise AssertionError(seen)
        page.wait_for_timeout(50)
    raise AssertionError(seen)

with urlopen(ORIGIN+"/health",timeout=3) as r:
    assert json.load(r)=={"ok":True,"service":"EarthWalk relay","protocol":1}
try:
    urlopen(Request(ORIGIN+"/online?v=1&action=create",headers={
        "Origin":"https://untrusted.invalid","Upgrade":"websocket"}),timeout=3)
    raise AssertionError("forbidden origin unexpectedly accepted")
except HTTPError as error:
    assert error.code==403,error

with TemporaryDirectory() as tmp,sync_playwright() as pw:
    path=Path(tmp)
    (path/"hosted.js").write_bytes((ROOT/"scripts/online/hosted.js").read_bytes())
    (path/"index.html").write_text("""<meta charset="utf-8"><script>
window.EW_HOSTED_RELAY="""+json.dumps(WS)+""";
if (location.hash === '#lan') {
  window.EW_LOCAL_LAN=true;window.EarthWalkOnline={untouched:true};
}
const WSNative = window.WebSocket;
window.WebSocket = class extends WSNative { constructor(url) { super(url); window.testSocket=this; } };
</script><script src="./hosted.js"></script>""")
    server=ThreadingHTTPServer(("127.0.0.1",0),partial(SimpleHTTPRequestHandler,directory=tmp))
    Thread(target=server.serve_forever,daemon=True).start()
    url=f"http://127.0.0.1:{server.server_port}/"
    browser=pw.chromium.launch(executable_path=os.environ.get("BROWSER_BIN") or None)

    def browser_client(suffix=""):
        page=browser.new_context().new_page()
        page.on("pageerror",lambda e:ERRORS.append(str(e)))
        page.goto(url+suffix)
        return page

    def join(page,nick,host_code):
        page.evaluate("args=>EarthWalkOnline.join(...args)",[nick,host_code])
        return collect(page,type="status",phase="connected")

    lan=browser_client("#lan")
    assert lan.evaluate("EarthWalkOnline.untouched")
    lan.context.close()
    host,b,c=[browser_client() for _ in range(3)]
    b.evaluate("EarthWalkOnline.join('Guest','invalid')")
    collect(b,type="status",phase="error")
    host.evaluate("EarthWalkOnline.create('Пилот')")
    a=collect(host,type="status",phase="connected")
    assert a["host"] and len(a["code"])==4
    bid=join(b,"Водитель",a["code"])["id"]
    collect(host,type="peer_join",id=bid,nick="Водитель")
    cid=join(c,"Спутник",a["code"])["id"]
    collect(b,type="peer_join",id=cid,nick="Спутник")
    sample={"mode":"air","model":1,"x":120333,"y":900,"z":-7,"yaw":0,"pitch":-.1,"roll":.04,
            "airborne":True,"boost":True,"teleport":True,"space":0,"speed":260}
    b.evaluate("state=>EarthWalkOnline.publish(JSON.stringify(state))",sample)
    assert collect(c,type="snapshot",id=bid)["state"]==sample
    assert collect(host,type="snapshot",id=bid)["state"]==sample
    b.evaluate("peer=>EarthWalkOnline.impact(peer)",cid)
    collect(c,type="impact",id=bid,target=cid)
    assert not any(x["type"]=="impact" for x in host.evaluate("JSON.parse(EarthWalkOnline.drain())"))
    # A transient guest disconnect rejoins the same room with a fresh socket identity.
    b.evaluate("testSocket.close(4000)")
    collect(c,type="peer_leave",id=bid)
    again=collect(b,type="status",phase="connected")
    assert again["id"]!=bid and again["code"]==a["code"]
    bid=again["id"]
    collect(c,type="peer_join",id=bid,nick="Водитель")
    # Three more guests fill the six-player room; an extra browser gets a clear error.
    rest=[browser_client() for _ in range(4)]
    for index,p in enumerate(rest[:3]):
        join(p,"Друг "+str(index),a["code"])
    rest[3].evaluate("code=>EarthWalkOnline.join('Лишний',code)",a["code"])
    assert "шесть" in collect(rest[3],type="status",phase="error")["message"]
    b.evaluate("EarthWalkOnline.leave()")
    collect(c,type="peer_leave",id=bid)
    host.evaluate("EarthWalkOnline.leave()")
    assert "закрыл" in collect(c,type="status",phase="error")["message"]
    assert not ERRORS, ERRORS
    browser.close()
    server.shutdown()
    print("EW HOSTED WORKER BROWSER OK: origin, lobby/session, state relay, hit, reconnect, capacity, close")
