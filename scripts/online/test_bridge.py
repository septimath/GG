"""3 independent Chromium clients exercise actual WebRTC; no test doubles.

Install peer@1.0.2 and run "peerjs --port 43222 --path /"; set BROWSER_BIN to
a Chromium executable. Use EW_TEST_PUBLIC=1 to try public signaling instead.
"""
import base64
import gzip
import json
import os
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from time import monotonic
from playwright.sync_api import sync_playwright

ONLINE = Path(__file__).resolve().parent
PUBLIC = os.environ.get("EW_TEST_PUBLIC") == "1"
PORT = int(os.environ.get("PEER_PORT", "43222"))
DEBUG = int(os.environ.get("EW_TEST_DEBUG", "0"))
ERRORS = []
ICE = {"iceServers":[]}
if os.environ.get("EW_TEST_TURN") == "1":
    ICE = {"iceTransportPolicy":"relay","iceServers":[
        {"urls":"turn:127.0.0.1:"+os.getenv("TURN_PORT","43478"),"username":"ew-test","credential":"local-only"}]}

def collect(page, predicate, seconds=25):
    deadline = monotonic() + seconds
    seen = []
    while monotonic() < deadline:
        seen.extend(page.evaluate("JSON.parse(EarthWalkOnline.drain())"))
        for event in seen:
            if predicate(event):
                return event
        if any(event.get("phase") == "error" for event in seen):
            raise AssertionError(seen)
        page.wait_for_timeout(100)
    raise AssertionError(seen)

def is_phase(phase):
    return lambda event: event.get("type") == "status" and event["phase"] == phase

def is_type(kind, **fields):
    return lambda event: event["type"] == kind and all(event.get(k) == v for k, v in fields.items())

def launch(browser, url):
    kwargs = {}
    if PUBLIC and os.environ.get("HTTPS_PROXY"):
        kwargs["proxy"] = {"server":os.environ["HTTPS_PROXY"],"bypass":"127.0.0.1,localhost"}
        kwargs["ignore_https_errors"] = True
    context = browser.new_context(**kwargs)
    page = context.new_page()
    if DEBUG:
        page.on("console", lambda m: print("BROWSER",m.text,flush=True))
    page.on("pageerror", lambda m: ERRORS.append(str(m)))
    page.goto(url)
    return page

with TemporaryDirectory() as tmp, sync_playwright() as driver:
    root = Path(tmp)
    (root / "peer.js").write_bytes(gzip.decompress(base64.b64decode((ONLINE / "peerjs-1.5.5.js.gz.b64").read_bytes())))
    (root / "bridge.js").write_bytes((ONLINE / "bridge.js").read_bytes())
    options={"debug":DEBUG}
    if not PUBLIC:
        options.update(host="127.0.0.1",port=PORT,path="/",secure=False,config=ICE)
    elif os.environ.get("EW_TEST_TURN") == "1":
        options["config"] = ICE
    config="window.EW_ONLINE_CONFIG="+json.dumps(options)+";"
    (root / "index.html").write_text('<meta charset="utf-8"><script>'+config+
        '</script><script src="peer.js"></script><script src="bridge.js"></script>')
    server = ThreadingHTTPServer(("127.0.0.1",0),partial(SimpleHTTPRequestHandler,directory=tmp))
    Thread(target=server.serve_forever,daemon=True).start()
    url=f"http://127.0.0.1:{server.server_port}"
    browser=driver.chromium.launch(executable_path=os.environ.get("BROWSER_BIN") or None,args=[] if PUBLIC and os.environ.get("EW_TEST_TURN") != "1" else ["--disable-features=WebRtcHideLocalIpsWithMdns","--force-webrtc-ip-handling-policy=default","--allow-loopback-in-peer-connection"])
    a,b,c=[launch(browser,url) for _ in range(3)]
    b.evaluate("EarthWalkOnline.join('x','bad')")
    collect(b,is_phase("error"))
    a.evaluate("EarthWalkOnline.create('Пилот 01')")
    host=collect(a,is_phase("connected"))
    assert host["host"] is True and len(host["code"]) == 4 and host["code"].isdigit()
    b.evaluate("code => EarthWalkOnline.join('Водитель',code)",host["code"])
    guest=collect(b,is_phase("connected")); assert guest["host"] is False
    collect(a,is_type("peer_join",id=guest["id"],nick="Водитель"))
    c.evaluate("code => EarthWalkOnline.join('Третий',code)",host["code"])
    guest3=collect(c,is_phase("connected"))
    collect(b,is_type("peer_join",id=guest3["id"],nick="Третий"))
    state=dict(mode="air",model=1,x=112300,y=300,z=-40,yaw=.25,pitch=-.2,roll=.45,speed=180,teleport=True,airborne=True,boost=True,space=0)
    b.evaluate("state=>EarthWalkOnline.publish(JSON.stringify(state))",state)
    assert collect(c,is_type("snapshot",id=guest["id"]))["state"]==state
    assert collect(a,is_type("snapshot",id=guest["id"]))["state"]==state
    a.evaluate("state=>EarthWalkOnline.publish(JSON.stringify(state))",state)
    assert collect(c,is_type("snapshot",id=host["id"]))["state"]==state
    b.evaluate("target=>EarthWalkOnline.impact(target)",guest3["id"])
    collect(c,is_type("impact",id=guest["id"],target=guest3["id"]))
    assert not any(e["type"]=="impact" for e in a.evaluate("JSON.parse(EarthWalkOnline.drain())"))
    b.evaluate("EarthWalkOnline.leave()")
    collect(c,is_type("peer_leave",id=guest["id"]))
    a.evaluate("EarthWalkOnline.leave()")
    failed=collect(c,is_phase("error"))
    assert "лобби" in failed["message"].lower()
    assert not ERRORS, ERRORS
    browser.close()
    server.shutdown()
    print("EW ONLINE WEBRTC OK: create, join, cross-guest relay, impact routing, leave and host close", "PUBLIC" if PUBLIC else "LOCAL")
