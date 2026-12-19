"""Read-only WebGL checks of a release. Chrome uses a new temporary context per scene."""
import argparse
import base64
import json
from math import ceil
from pathlib import Path
import re
import shutil
import statistics
import time

import psutil
from playwright.sync_api import sync_playwright


def capture(page, name):
    jpg = page.screenshot(type="jpeg", quality=83, timeout=90000)
    Path("build", name + ".jpg").write_bytes(jpg)
    if args.preview:
        data = base64.b64encode(jpg).decode()
        for offset in range(0, len(data), 6000):
            print("VIEW", name, offset, data[offset:offset+6000], flush=True)


def review(pw, route):
    browser = pw.chromium.launch(executable_path=shutil.which("google-chrome"),
                                 args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader",
                                       "--disable-dev-shm-usage"])
    try:
        page = browser.new_page(viewport={"width": 960, "height": 600}, device_scale_factor=1)
        errors, messages = [], []
        def log(msg):
            messages.append(msg.text)
            if msg.type == "error" or "SCRIPT ERROR" in msg.text:
                errors.append(msg.text)
        page.on("console", log)
        page.on("pageerror", lambda e: errors.append(str(e)))
        page.on("response", lambda r: errors.append(r.url) if r.status >= 400 else None)
        def wait(prefix):
            end = time.monotonic()+150
            while time.monotonic()<end:
                if errors:
                    raise AssertionError(errors)
                for line in messages:
                    if line.startswith(prefix):
                        return line
                page.wait_for_timeout(200)
            raise TimeoutError((route, prefix, messages[-10:]))
        start = time.monotonic()
        page.goto(args.url+"#"+route, wait_until="domcontentloaded", timeout=90000)
        revision = page.locator('meta[name="earthwalk-revision"]').get_attribute("content")
        assert revision == args.revision, (revision, args.revision)
        world = wait("EW WORLD")
        print("READY", route, revision, world, round((time.monotonic()-start)*1000), flush=True)
        page.wait_for_timeout(2500)
        if route == "avenue" and args.sample:
            cdp = browser.new_browser_cdp_session()
            print("RENDERER", browser.version, cdp.send("SystemInfo.getInfo")["gpu"]["auxAttributes"].get("glRenderer"))
            for q in [1,0,2,3]:
                if q != 1:
                    messages.clear()
                    page.keyboard.press(str(q+1))
                    wait("EW SETTINGS quality "+str(q))
                page.evaluate("""() => new Promise(done => {
                    let n=0; function tick(){if(++n>24)done(true);else requestAnimationFrame(tick)} tick()
                })""")
                samples = page.evaluate("""() => new Promise(done => {
                    const times=[]; function frame(t){times.push(t);if(times.length<=120)
                    requestAnimationFrame(frame);else done(times.slice(1).map((x,i)=>x-times[i]))}
                    requestAnimationFrame(frame)
                })""")
                ms = sorted(samples)
                proc = cdp.send("SystemInfo.getProcessInfo")["processInfo"]
                rss = max(psutil.Process(int(p["id"])).memory_info().rss for p in proc if p["type"]=="renderer")
                stats = dict(preset=q, frames=len(ms), fps=1000/statistics.mean(ms),
                             low=1000/statistics.mean(ms[-ceil(len(ms)*.01):]),
                             p50=statistics.median(ms), p95=ms[ceil(len(ms)*.95)-1],
                             rss_mib=rss/1048576)
                print("FRAME", json.dumps(stats), flush=True)
                if q in [1,3]:
                    capture(page, route+"-"+str(q))
        else:
            capture(page, route)
        assert not errors, errors
    finally:
        browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("url")
    parser.add_argument("--revision", required=True)
    parser.add_argument("--sample", action="store_true")
    parser.add_argument("--preview", action="store_true")
    parser.add_argument("--routes", nargs="+", default=["park", "severnygreen", "kargopolskaya",
        "metro", "pestelya9", "korsakova", "otrada", "greenpark-boulevard", "avenue"])
    args = parser.parse_args()
    Path("build").mkdir(exist_ok=True)
    with sync_playwright() as pw:
        for route in args.routes:
            review(pw, route)
