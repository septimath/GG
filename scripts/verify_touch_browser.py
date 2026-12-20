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
HIT_H = max(44, 40 * U)
ACTION_Y = LEFT[1] - 69 * U - HIT_H / 2
ACTION_OFFSET = 33 * U
RIGHT_ACTION_Y = RIGHT[1] + 8 * U
VIEW = re.compile(r"view=(-?[0-9.]+),(-?[0-9.]+)")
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

    def views():
        return [tuple(map(float, m.groups())) for line in lines
                if line.startswith("EW STATS") and (m := VIEW.search(line))]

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
        page.locator("#player-name").fill("Player")
        page.locator("#identity button").tap()
        log("EW WORLD")
        page.keyboard.press("F3")  # read diagnostics; gameplay input below is touch only
        origin = until(lambda: stats()[-1] if stats() else None, "walking diagnostics")
        initial = tuple(map(float, origin.groups()[:2]))
        initial_yaw = views()[-1][0]
        # Start in the former right stick's area, below the button hitboxes.
        # A drag there must be a camera gesture, not a second walking stick.
        swipe_start = (RIGHT[0], RIGHT[1] + 44 * U)
        touch("touchStart", [(1, LEFT), (2, swipe_start)])
        touch("touchMove", [(1, (LEFT[0], LEFT[1] + 45 * U)),
                            (2, (swipe_start[0] - 45 * U, swipe_start[1]))])
        until(lambda: stats() and math.dist(initial, tuple(map(float, stats()[-1].groups()[:2]))) > .000008
              and abs(views()[-1][0] - initial_yaw) > .06, "simultaneous walking and camera swipe")
        touch("touchEnd")
        page.wait_for_timeout(300)
        if target := os.environ.get("TOUCH_WALK_SCREENSHOT"):
            page.keyboard.press("F3")
            page.wait_for_timeout(150)
            page.screenshot(path=target)
            page.keyboard.press("F3")

        lines.clear()
        standing = float(until(lambda: stats()[-1] if stats() else None, "jump baseline").group(3))
        tap(RIGHT[0] + ACTION_OFFSET, RIGHT_ACTION_Y)
        until(lambda: stats() and float(stats()[-1].group(3)) > standing + .3, "right-thumb jump")

        view_count = sum(line.startswith("EW VIEW ") for line in lines)
        for i in range(2):
            tap(W / 2, 36)
            until(lambda: sum(line.startswith("EW VIEW ") for line in lines) > view_count + i, "top row view button")
        tap(W / 2 - 68 * U, 36)
        log("EW MAP (")
        # Resume sits in the left half of the sticky map action row.
        tap(104, 175)
        log("EW RESUME")

        # Free flight puts altitude under the right thumb, near its stick.
        extra_row = ACTION_Y - HIT_H - 4 * U
        tap(LEFT[0], extra_row)
        log("EW FLY true")
        lines.clear()
        altitude = float(until(lambda: stats()[-1] if stats() else None, "free flight start").group(3))
        touch("touchStart", [(1, LEFT), (2, (RIGHT[0] + ACTION_OFFSET, RIGHT_ACTION_Y))])
        until(lambda: stats() and float(stats()[-1].group(3)) > altitude + 3, "right-thumb ascent")
        touch("touchEnd")
        page.wait_for_timeout(850)
        high = float(stats()[-1].group(3))
        touch("touchStart", [(2, (RIGHT[0] - ACTION_OFFSET, RIGHT_ACTION_Y))])
        until(lambda: stats() and float(stats()[-1].group(3)) < high - 2, "right-thumb descent")
        touch("touchEnd")
        if target := os.environ.get("TOUCH_FREE_SCREENSHOT"):
            page.keyboard.press("F3")
            page.wait_for_timeout(150)
            page.screenshot(path=target, timeout=45000)
            page.keyboard.press("F3")
        tap(LEFT[0], ACTION_Y)
        log("EW FLY false")

        # Select a car through the touch picker, then drive using the left stick.
        tap(LEFT[0] - ACTION_OFFSET, ACTION_Y)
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
        tap(W / 2 + 68 * U, 36)
        log("EW DRIVE false")

        lines.clear()
        page.goto(url + "?touch=2#biplane")
        page.locator("#player-name").fill("Player")
        page.locator("#identity button").tap()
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
            return values and float(values[-1].group(3)) > start_height + 2 and abs(views()[-1][0]) > .12

        until(took_off, "take-off with gas, inverted elevator and separate camera swipe", 70000)
        touch("touchEnd")
        if target := os.environ.get("TOUCH_AIR_SCREENSHOT"):
            page.keyboard.press("F3")
            page.wait_for_timeout(150)
            page.screenshot(path=target)
        lines.clear()
        page.goto(url + "?touch=3#helicopter")
        page.locator("#player-name").fill("Player")
        page.locator("#identity button").tap()
        log("EW PLANE on")
        page.keyboard.press("F3")
        low = float(until(lambda: stats()[-1] if stats() else None, "helicopter baseline").group(3))
        touch("touchStart", [(7, (RIGHT[0] + ACTION_OFFSET, RIGHT_ACTION_Y))])
        log("EW HELI airborne")
        until(lambda: stats() and float(stats()[-1].group(3)) > low + 3, "helicopter ascent on button")
        touch("touchEnd")
        page.wait_for_timeout(900)
        airborne = stats()[-1]
        high = float(airborne.group(3))
        initial = tuple(map(float, airborne.groups()[:2]))
        touch("touchStart", [(8, LEFT), (9, (W * .52, H * .4))])
        touch("touchMove", [(8, (LEFT[0], LEFT[1] - 37 * U)),
                            (9, (W * .52 + 45, H * .4 + 10))])
        until(lambda: stats() and math.dist(initial, tuple(map(float, stats()[-1].groups()[:2]))) > .000006
              and abs(views()[-1][0]) > .10, "helicopter horizontal stick and separate camera")
        touch("touchEnd")
        touch("touchStart", [(7, (RIGHT[0] - ACTION_OFFSET, RIGHT_ACTION_Y))])
        until(lambda: stats() and float(stats()[-1].group(3)) < high - 1, "helicopter descent on button")
        touch("touchEnd")
        if target := os.environ.get("TOUCH_HELI_SCREENSHOT"):
            page.keyboard.press("F3")
            page.wait_for_timeout(150)
            page.screenshot(path=target)
        assert not errors,errors
        print("EW TOUCH OK: universal swipes, jump, map, right-thumb altitude, driving, fixed-wing and helicopter")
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
