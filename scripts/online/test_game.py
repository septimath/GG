"""Two real WebRTC browsers use the exported Godot game's lobby and controls."""
import json
import os
import re
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from time import monotonic

from playwright.sync_api import sync_playwright

SITE = Path(os.environ.get("EW_ONLINE_GAME_SITE", "site")).resolve()
CONFIG = {"host":"127.0.0.1","port":int(os.getenv("PEER_PORT","43222")),"path":"/","secure":False,
          "config":{"iceTransportPolicy":"relay","iceServers":[
              {"urls":"turn:127.0.0.1:"+os.getenv("TURN_PORT","43478"),"username":"ew-test","credential":"local-only"}]}}
ERRORS = []

def wait(page, logs, pattern, seconds=90):
    deadline=monotonic()+seconds
    match=re.compile(pattern)
    while monotonic()<deadline:
        if ERRORS: raise AssertionError(ERRORS)
        for line in logs:
            if found:=match.search(line): return found
        page.wait_for_timeout(170)
    if filename:=os.getenv("EW_ONLINE_FAILURE_SCREEN"):
        page.screenshot(path=filename,timeout=10_000)
    raise AssertionError((pattern,logs[-28:]))

def open_client(browser,url,name):
    client=browser.new_context(viewport={"width":960,"height":640})
    page=client.new_page()
    logs=[]
    def observe(event):
        if event.type=="error" or "SCRIPT ERROR:" in event.text:
            ERRORS.append((name,event.text))
        if event.text.startswith("EW "):
            logs.append(event.text)
            print(name,event.text,flush=True)
    page.on("console",observe)
    page.on("pageerror",lambda error:ERRORS.append((name,str(error))))
    page.on("crash",lambda _:ERRORS.append((name,"Chromium page crashed")))
    page.add_init_script("window.EW_ONLINE_CONFIG="+json.dumps(CONFIG))
    page.goto(url)
    page.locator("#player-name").fill(name)
    page.locator("#identity button").click()
    wait(page,logs,r"^EW MODE MENU$")
    page.wait_for_timeout(500)
    page.mouse.click(632,399)
    wait(page,logs,r"^EW MODE LOBBY$")
    page.wait_for_timeout(600)
    page.mouse.click(330,360)
    page.keyboard.press("Control+a")
    page.keyboard.type(name)
    page.wait_for_timeout(350)
    return page,logs

def enter(page,logs):
    # Only the host needs to confirm after the room receives its code.
    if not any(line.startswith("EW MODE ONLINE ") for line in logs):
        page.wait_for_timeout(500)
        page.mouse.click(480,410)
    wait(page,logs,r"^EW MODE ONLINE ")
    page.wait_for_timeout(400)
    page.mouse.click(165,200)
    page.keyboard.press("1")
    wait(page,logs,r"^EW WORLD ")

def main():
    server=ThreadingHTTPServer(("127.0.0.1",0),partial(SimpleHTTPRequestHandler,directory=SITE))
    Thread(target=server.serve_forever,daemon=True).start()
    url=f"http://127.0.0.1:{server.server_port}/"
    with sync_playwright() as p:
        browser=p.chromium.launch(executable_path=os.getenv("BROWSER_BIN") or None,args=[
            "--disable-dev-shm-usage","--enable-unsafe-swiftshader","--use-angle=swiftshader",
            "--disable-renderer-backgrounding","--disable-background-timer-throttling","--disable-backgrounding-occluded-windows",
            "--disable-features=WebRtcHideLocalIpsWithMdns","--force-webrtc-ip-handling-policy=default","--allow-loopback-in-peer-connection"])
        a,al=open_client(browser,url,"Nikolai")
        a.mouse.click(330,426)
        room=wait(a,al,r"^EW ONLINE ROOM ([0-9]{4})$")[1]
        b,bl=open_client(browser,url,"Anna")
        b.mouse.click(610,426)
        b.wait_for_timeout(350)
        b.keyboard.type(room[:3])
        b.mouse.click(480,410)
        b.wait_for_timeout(250)
        assert not any(line.startswith("EW ONLINE ROOM") for line in bl)
        b.mouse.click(480,330)
        b.keyboard.press("Control+a")
        b.keyboard.type(room)
        b.mouse.click(480,410)
        wait(b,bl,r"^EW ONLINE ROOM "+room+r"$")
        wait(a,al,r"^EW ONLINE PEER joined$")
        wait(b,bl,r"^EW ONLINE PEER joined$")
        enter(a,al)
        enter(b,bl)
        wait(a,al,r"^EW ONLINE REMOTE walk")
        wait(b,bl,r"^EW ONLINE REMOTE walk")
        if label_shot:=os.getenv("ONLINE_GAME_ROSTER_SCREENSHOT"):
            a.bring_to_front()
            a.keyboard.down("w")
            a.wait_for_timeout(3600)
            a.keyboard.up("w")
            b.screenshot(path=label_shot)
        a.bring_to_front()
        a.keyboard.press("g")
        wait(a,al,r"^EW TRANSPORT PICKER car")
        a.keyboard.press("Enter")
        wait(a,al,r"^EW DRIVE true")
        wait(b,bl,r"^EW ONLINE REMOTE car")
        a.keyboard.press("e")
        wait(a,al,r"^EW DRIVE false")
        a.keyboard.press("b")
        wait(a,al,r"^EW TRANSPORT PICKER air")
        a.keyboard.press("Enter")
        wait(a,al,r"^EW PAD 0")
        wait(b,bl,r"^EW ONLINE REMOTE air")
        # Both peers get the same map/vehicle controls.
        b.bring_to_front()
        b.keyboard.press("g")
        wait(b,bl,r"^EW TRANSPORT PICKER car")
        b.keyboard.press("Enter")
        wait(b,bl,r"^EW DRIVE true")
        wait(a,al,r"^EW ONLINE REMOTE car")
        if os.getenv("ONLINE_GAME_SCREENSHOT"):
            b.screenshot(path=os.environ["ONLINE_GAME_SCREENSHOT"])
        assert not ERRORS,ERRORS
        print("EW ONLINE GAME CHROMIUM OK",flush=True)
        browser.close()
    server.shutdown()

if __name__=="__main__":
    main()
