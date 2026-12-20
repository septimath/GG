"""Smoke the UI against a loopback Worker, not the live production rooms.

Build with EW_HOSTED_RELAY=ws://127.0.0.1:43921/online and run miniflare.mjs
before invoking. Set EW_PUBLIC_SHOTS to capture a real game canvas. The
default uses one full WebGL game plus two real browser protocol clients to
stay within CI memory. EW_PUBLIC_FULL_SECOND_WORLD=1 loads two additional
Godot Web clients and checks remote walk views in the same room.
"""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from time import monotonic
import base64, json, os, shutil
from playwright.sync_api import sync_playwright

OUT = os.getenv("EW_PUBLIC_SHOTS")
CHROME = os.getenv("BROWSER_BIN") or shutil.which("google-chrome")
CAPTURE = """(() => {
 const old=HTMLCanvasElement.prototype.getContext;
 HTMLCanvasElement.prototype.getContext=function(name,opts){
   return old.call(this,name,name==='webgl2'?{...opts,preserveDrawingBuffer:true}:opts);
 };
})()"""

def want(page, condition, what, seconds=55):
    before = monotonic()
    while monotonic()-before < seconds:
        if condition(): return
        page.wait_for_timeout(180)
    raise AssertionError(what)

def screenshot(page, name):
    if not OUT: return
    folder=Path(OUT)
    folder.mkdir(exist_ok=True,parents=True)
    raw=page.evaluate("document.getElementById('canvas').toDataURL('image/png').split(',')[1]")
    (folder/f"{name}.png").write_bytes(base64.b64decode(raw))

with TemporaryDirectory() as base, sync_playwright() as pw:
    (Path(base)/"GG").symlink_to(Path("site").resolve(),target_is_directory=True)
    (Path(base)/"wire.html").write_text("<!doctype html><title>OTRADES loopback peer</title>")
    serve=ThreadingHTTPServer(("127.0.0.1",0),partial(SimpleHTTPRequestHandler,directory=base))
    Thread(target=serve.serve_forever,daemon=True).start()
    browser=pw.chromium.launch(executable_path=CHROME,args=[
        "--no-sandbox","--disable-dev-shm-usage","--use-gl=angle","--use-angle=swiftshader",
        "--enable-unsafe-swiftshader","--disable-renderer-backgrounding"
    ])
    url=f"http://127.0.0.1:{serve.server_port}/GG/"
    def start(nick, server_index):
        context=browser.new_context(viewport={"width":1366,"height":768},device_scale_factor=1,service_workers="block")
        page=context.new_page()
        errors,logs,frames=[],[],[]
        if OUT: page.add_init_script(CAPTURE)
        def note(msg):
            value=msg.text
            if msg.type=="error" or "SCRIPT ERROR" in value: errors.append(value)
            if value.startswith("EW "):
                logs.append(value)
                if not value.startswith("EW STATS"): print(nick,value,flush=True)
        def receive(value):
            try: frames.append(json.loads(value))
            except (TypeError, ValueError): pass
        page.on("console",note)
        page.on("pageerror",lambda e:errors.append(str(e)))
        page.on("websocket",lambda ws:ws.on("framereceived",receive))
        page.goto(url,wait_until="domcontentloaded")
        page.locator("#player-name").fill(nick)
        page.locator("#identity button").click()
        want(page,lambda:"EW MODE MENU" in logs,logs)
        if nick=="Admin": screenshot(page,"landing")
        page.mouse.click(950,480)
        page.wait_for_function("""JSON.parse(window.EarthWalkOnline.directory()).length===3 &&
          JSON.parse(window.EarthWalkOnline.directory()).every(row=>row.status==='online' && row.ping>0)""",timeout=35000)
        listed=json.loads(page.evaluate("window.EarthWalkOnline.directory()"))
        assert all(row["capacity"]==10 and 0<=row["count"]<=10 for row in listed)
        if nick=="Admin":
            assert [r["count"] for r in listed]==[0,0,0],listed
            screenshot(page,"servers")
        page.mouse.click(463,240)
        page.keyboard.press("Control+a")
        page.keyboard.type(nick)
        page.wait_for_timeout(350)
        page.mouse.click(379+304*server_index,602)
        room=f"otradnoye-{server_index+1}"
        want(page,lambda:any(f"EW MODE ONLINE {room}" in s for s in logs),logs)
        want(page,lambda:any(m.get("type")=="world" for m in frames),frames)
        return page,context,errors,logs,frames
    def peer(nick, server_index):
        context=browser.new_context(service_workers="block")
        page=context.new_page()
        frames,errors=[],[]
        page.on("pageerror",lambda e:errors.append(str(e)))
        def receive(value):
            try: frames.append(json.loads(value))
            except (TypeError,ValueError): pass
        page.on("websocket",lambda ws:ws.on("framereceived",receive))
        page.goto(url.replace("/GG/","/wire.html"))
        port=int(os.getenv("EW_RELAY_PORT","43921"))
        page.evaluate("""({endpoint,nick})=>{
            const ws=window.socket=new WebSocket(endpoint);
            ws.addEventListener('open',()=>ws.send(JSON.stringify({type:'hello',nick})));
        }""",{"endpoint":f"ws://127.0.0.1:{port}/online?v=1&action=public&server=otradnoye-{server_index+1}","nick":nick})
        want(page,lambda:any(m.get("type")=="world" for m in frames),frames)
        return page,context,errors,[],frames
    full_multi=os.getenv("EW_PUBLIC_FULL_SECOND_WORLD")=="1"
    admin,ac,ax,al,af=start("Admin",0)
    guest,gc,gx,gl,gf=(start if full_multi else peer)("Guest",0)
    solo,sc,sx,sl,sf=(start if full_multi else peer)("Other",1)
    want(admin,lambda:any(m.get("type")=="roster" and len(m.get("players",[]))==2 for m in af),af)
    def me(frames):
        return next(m for m in frames if m.get("type")=="status" and m.get("phase")=="connected")
    assert me(af)["admin"] and not me(gf)["admin"] and me(sf)["admin"]
    assert any(m.get("type")=="roster" and any(x.get("nick")=="Admin" and x.get("admin") for x in m["players"])
               for m in gf), "Typed nickname did not reach other players"
    assert all(m.get("type")!="roster" or len(m.get("players",[]))==1 for m in sf)
    # Browser bridge to real Worker and guest, before entering the 3D scene.
    admin.evaluate("window.EarthWalkOnline.worldSet(JSON.stringify({weather:3,hour:22}))")
    want(guest,lambda:any(m.get("type")=="world" and m["settings"]["weather"]==3 and m["settings"]["hour"]==22 for m in gf),gf)
    assert all(m.get("type")!="world" or m["settings"]["weather"]!=3 for m in sf)
    late,lc,lx,_,lf=peer("Поздний вход",0)
    assert next(m for m in lf if m["type"]=="world")["settings"]["hour"]==22
    late.evaluate("window.socket.send(JSON.stringify({type:'leave'}))")
    lc.close()
    sc.close()
    admin.bring_to_front()
    admin.mouse.click(163,197)
    want(admin,lambda:any(s.startswith("EW WORLD") for s in al),al,100)
    if not OUT:
        # Reduce unrelated rendering work on software CI; network/HUD logic
        # is independent of the selected quality preset.
        admin.keyboard.press("1")
        want(admin,lambda:"EW SETTINGS quality 0" in al,al)
    admin.keyboard.press("Escape")
    want(admin,lambda:"EW SETTINGS MENU true" in al,al)
    screenshot(admin,"esc-online")
    admin.mouse.click(121,305)
    admin.wait_for_timeout(400)
    screenshot(admin,"roster")
    admin.mouse.click(128,75)
    admin.wait_for_timeout(400)
    admin.mouse.click(136,440)
    admin.wait_for_timeout(450)
    screenshot(admin,"world-settings")
    if os.getenv("EW_PUBLIC_GUI_EDIT")=="1":
        # Desktop world menu, row 3. Verify the user-facing control actually
        # traverses Godot -> browser bridge -> relay -> separate guest page.
        admin.mouse.click(455,323)
        admin.wait_for_timeout(450)
        screenshot(admin,"weather-choices")
        admin.keyboard.press("ArrowUp")
        admin.wait_for_timeout(300)
        admin.keyboard.press("Enter")
        want(guest,lambda:any(m.get("type")=="world" and m["revision"]>1 and m["settings"]["weather"]!=3 and m["settings"]["hour"]==22 for m in gf),"weather change from real world settings")
        print("EW PUBLIC GUI EDIT OK",flush=True)
    if full_multi:
        guest.bring_to_front()
        guest.mouse.click(163,197)
        want(guest,lambda:any(s.startswith("EW WORLD") for s in gl),gl,120)
        want(guest,lambda:any(s.startswith("EW ONLINE REMOTE walk") for s in gl),gl)
        want(admin,lambda:any(s.startswith("EW ONLINE REMOTE walk") for s in al),al)
    assert not (ax or gx or sx or lx),(ax,gx,sx,lx)
    gc.close()
    ac.close()
    browser.close()
    print("EW PUBLIC WEB OK", "three Godot clients" if full_multi else "Godot and browser wire peers", flush=True)
