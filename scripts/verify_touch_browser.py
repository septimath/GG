"""Exercise the exported game through real Chromium multitouch, not keyboard substitutes."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import math
import os
import re
import shutil
from tempfile import TemporaryDirectory
from threading import Thread

from playwright.sync_api import sync_playwright

W, H = 844, 390
U = min(W / 375, H / 350)
LEFT = (76 * U, H - 83 * U)
RIGHT = (W - LEFT[0], LEFT[1])
STAT = re.compile(r"мс\s+(\d+\.\d+)\s+(\d+\.\d+)\s+·\s+([\d.]+) м")

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *_args):
        pass

def verify(pw, url):
    chrome = os.environ.get("BROWSER_BIN") or shutil.which("google-chrome")
    kwargs = {"executable_path": chrome} if chrome else {}
    browser = pw.chromium.launch(**kwargs, args=[
        "--disable-dev-shm-usage", "--enable-unsafe-swiftshader", "--use-angle=swiftshader",
    ])
    device = dict(pw.devices["Pixel 7"])
    device.update(viewport={"width": W, "height": H},
                  screen={"width": W, "height": H}, device_scale_factor=float(os.environ.get('TOUCH_DPR','1')))
    page = browser.new_page(**device)
    cdp = page.context.new_cdp_session(page)
    lines, errors = [], []
    def receive(message):
        lines.append(message.text)
        if message.type == "error" or "SCRIPT ERROR:" in message.text:
            errors.append(message.text)
    page.on("console", receive)
    page.on("pageerror", lambda error: errors.append(str(error)))

    def until(test, label, timeout=45000):
        import time
        deadline = time.monotonic() + timeout / 1000
        while time.monotonic() < deadline:
            assert not errors, errors
            result = test()
            if result:
                return result
            page.wait_for_timeout(110)
        raise AssertionError((label, lines[-14:], errors))

    def log(prefix):
        return until(lambda: next((line for line in reversed(lines) if line.startswith(prefix)), None), prefix)

    def stats():
        return [m for line in lines if line.startswith("EW STATS") and (m := STAT.search(line))]

    def touch(kind, points=()):
        cdp.send("Input.dispatchTouchEvent", {
            "type": kind,
            "touchPoints": [{"id": i, "x": round(pos[0]), "y": round(pos[1])} for i, pos in points],
        })

    def tap(x, y):
        touch("touchStart", [(0, (x, y))])
        page.wait_for_timeout(100)
        touch("touchEnd")

    try:
        page.goto(url + "#park")
        log("EW WORLD")
        page.keyboard.press("F3")  # read diagnostics; gameplay input below is touch only
        origin = until(lambda: stats()[-1] if stats() else None, "walking diagnostics")
        initial = tuple(map(float, origin.groups()[:2]))
        touch("touchStart", [(1, LEFT), (2, RIGHT)])
        touch("touchMove", [(1, (LEFT[0], LEFT[1] + 45 * U)),
                            (2, (RIGHT[0] + 40 * U, RIGHT[1]))])
        until(lambda: stats() and math.dist(initial, tuple(map(float, stats()[-1].groups()[:2]))) > .000008,
              "simultaneous walking and look sticks")
        touch("touchEnd")
        page.wait_for_timeout(300)
        if target := os.environ.get("TOUCH_WALK_SCREENSHOT"):
            page.keyboard.press("F3")
            page.wait_for_timeout(150)
            page.screenshot(path=target)
            page.keyboard.press("F3")

        tap(W / 2 - 94 * U, 87 * U)
        log("EW MAP (")
        tap(438, 43)
        log("EW RESUME")

        # Select a car through the touch picker, then drive using the left stick.
        tap((10 + 37) * U, H - 169 * U)
        log("EW TRANSPORT PICKER car")
        page.wait_for_timeout(300)
        if target := os.environ.get("TOUCH_PICKER_SCREENSHOT"):
            page.screenshot(path=target)
        tap(543, 342)
        log("EW DRIVE true")
        lines.clear()
        start = until(lambda: stats()[-1] if stats() else None, "driving diagnostics")
        initial = tuple(map(float, start.groups()[:2]))
        touch("touchStart", [(3, LEFT)])
        touch("touchMove", [(3, (LEFT[0], LEFT[1] - 43 * U))])
        until(lambda: stats() and math.dist(initial, tuple(map(float, stats()[-1].groups()[:2]))) > .000012,
              "accelerating a car with the left stick")
        touch("touchEnd")

        lines.clear()
        page.goto(url + "?touch=2#biplane")
        log("EW PAD 0 ")
        page.keyboard.press("F3")
        before = until(lambda: stats()[-1] if stats() else None, "aircraft diagnostics")
        start_height = float(before.group(3))
        swipe=(W*.52,H*.40)
        touch("touchStart", [(4, LEFT), (5, RIGHT), (6, swipe)])
        touch("touchMove", [(4, (LEFT[0], LEFT[1] - 43*U)),
                            (5, (RIGHT[0], RIGHT[1] + 33*U)),
                            (6, (swipe[0]+55, swipe[1]+21))])

        def took_off():
            values=stats()
            return values and float(values[-1].group(3)) > start_height + 2

        until(took_off, "take-off with gas, inverted elevator and separate camera swipe", 70000)
        touch("touchEnd")
        if target := os.environ.get("TOUCH_AIR_SCREENSHOT"):
            page.keyboard.press("F3")
            page.wait_for_timeout(150)
            page.screenshot(path=target)
        assert not errors,errors
        print("EW TOUCH OK: walk, simultaneous sticks, map, driving and aircraft take-off")
    finally:
        browser.close()

with TemporaryDirectory() as directory, sync_playwright() as pw:
    site = Path(os.environ.get("OTRADES_TOUCH_SITE","site")).resolve()
    (Path(directory) / "GG").symlink_to(site, target_is_directory=True)
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Quiet, directory=directory))
    Thread(target=server.serve_forever, daemon=True).start()
    try:
        verify(pw, f"http://127.0.0.1:{server.server_port}/GG/")
    finally:
        server.shutdown()
