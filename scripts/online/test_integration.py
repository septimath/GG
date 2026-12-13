"""Exercise the exported game through its canvas with a real lightweight peer."""
import json
import os
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from time import monotonic

from playwright.sync_api import sync_playwright
from test_game import CONFIG, ERRORS, SITE, enter, open_client, wait

def packet(page,select,limit=30):
    deadline=monotonic()+limit
    seen=[]
    while monotonic()<deadline:
        if ERRORS: raise AssertionError(ERRORS)
        events=page.evaluate("JSON.parse(EarthWalkOnline.drain())")
        seen.extend(events)
        for event in events:
            if select(event): return event
            if event.get("phase")=="error": raise AssertionError(event)
        page.wait_for_timeout(120)
    raise AssertionError(seen[-8:])

def is_state(mode):
    return lambda event:event.get("type")=="snapshot" and event["state"]["mode"]==mode

with TemporaryDirectory() as tmp, sync_playwright() as p:
    root=Path(tmp)
    (root/"game").symlink_to(SITE,target_is_directory=True)
    html=(SITE/"index.html").read_text()
    bridge=next(p.name for p in SITE.glob("ew-online-*.js") if p.name in html)
    (root/"peer.html").write_text(
        '<meta charset=utf-8><script src="/game/peerjs-1.5.5.min.js"></script>'
        '<script src="/game/'+bridge+'"></script>')
    server=ThreadingHTTPServer(("127.0.0.1",0),partial(SimpleHTTPRequestHandler,directory=root))
    Thread(target=server.serve_forever,daemon=True).start()
    url=f"http://127.0.0.1:{server.server_port}"
    browser=p.chromium.launch(executable_path=os.getenv("BROWSER_BIN") or None,args=[
        "--disable-dev-shm-usage","--enable-unsafe-swiftshader","--use-angle=swiftshader",
        "--disable-renderer-backgrounding","--disable-background-timer-throttling","--disable-backgrounding-occluded-windows",
        "--disable-features=WebRtcHideLocalIpsWithMdns","--force-webrtc-ip-handling-policy=default","--allow-loopback-in-peer-connection"])
    a,logs=open_client(browser,url+"/game/","Nikolai")
    a.mouse.click(330,350)
    room=wait(a,logs,r"^EW ONLINE ROOM ([0-9]{4})$",35)[1]
    lite=browser.new_context()
    b=lite.new_page()
    b.add_init_script("window.EW_ONLINE_CONFIG="+json.dumps(CONFIG))
    b.goto(url+"/peer.html")
    b.evaluate("code=>EarthWalkOnline.join('Anna',code)",room)
    packet(b,lambda payload:payload.get("phase")=="connected")
    wait(a,logs,r"^EW ONLINE PEER joined$")
    a.bring_to_front()
    enter(a,logs)
    walk=packet(b,is_state("walk"))["state"]
    buddy=walk|{"x":walk["x"]-7,"speed":0,"teleport":True}
    for mode in ("walk","car","air"):
        b.evaluate("state=>EarthWalkOnline.publish(JSON.stringify(state))",buddy|{"mode":mode})
        wait(a,logs,r"^EW ONLINE REMOTE "+mode)
        if mode=="walk" and (shot:=os.getenv("ONLINE_GAME_ROSTER_SCREENSHOT")):
            a.screenshot(path=shot,timeout=30_000)
    a.bring_to_front()
    a.keyboard.press("g")
    wait(a,logs,r"^EW TRANSPORT PICKER car")
    a.keyboard.press("Enter")
    wait(a,logs,r"^EW DRIVE true")
    packet(b,is_state("car"))
    a.keyboard.press("g")
    wait(a,logs,r"^EW DRIVE false")
    a.keyboard.press("b")
    wait(a,logs,r"^EW TRANSPORT PICKER air")
    a.keyboard.press("Enter")
    wait(a,logs,r"^EW PAD 0")
    packet(b,is_state("air"))
    if os.getenv("EW_ONLINE_TEST_CONTACT")=="1":
        a.keyboard.down("w")
        try:
            wait(a,logs,r"^EW PLANE airborne",70)
            airborne=lambda event:is_state("air")(event) and event["state"]["airborne"]
            first=packet(b,airborne,40)["state"]
        finally:
            a.keyboard.up("w")
        got_contact=False
        deadline=monotonic()+30
        motion=first
        while monotonic()<deadline and not got_contact:
            for event in b.evaluate("JSON.parse(EarthWalkOnline.drain())"):
                if airborne(event): motion=event["state"]
                if event.get("type")=="impact": got_contact=True
            if not got_contact:
                b.evaluate("s=>EarthWalkOnline.publish(JSON.stringify(s))",motion|{"x":motion["x"]+.9,"teleport":False})
                a.wait_for_timeout(145)
        assert got_contact,logs[-16:]
        wait(a,logs,r"^EW ONLINE AIR COLLISION$")
        print("EW ONLINE AIR CONTACT CHROMIUM OK",flush=True)
    b.evaluate("EarthWalkOnline.leave()")
    assert not ERRORS
    print("EW ONLINE GAME CHROMIUM OK",flush=True)
    browser.close()
    server.shutdown()
