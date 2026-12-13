"""Measure identical, warmed WebGL views. Does not modify the game or its release.
Run with Python 3.12, Playwright's full Chromium and optionally psutil for RSS.
python scripts/profile_web.py --godot /path/to/godot --out build/profile --rounds 3
To re-test a saved build or alternate two builds, use --reuse and --compare PATH.
"""
import argparse
import json
import os
import shutil
import statistics
import subprocess
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from math import ceil
from pathlib import Path
from threading import Thread

from playwright.sync_api import sync_playwright

ROUTES = {"default": 0, "khachaturyana12": 14, "fort": 6, "avenue": 9,
          "severnygreen": 31, "greenpark": 36, "korsakova": 13, "stream": 0}


def export_profile(godot, output, source):
    game = output / "sample"
    site = output / "GG"
    game.mkdir(parents=True, exist_ok=False)
    site.mkdir(parents=True, exist_ok=True)
    shutil.copytree(source / "game", game, dirs_exist_ok=True, ignore=shutil.ignore_patterns(".godot"))
    main = game / "main.gd"
    src = main.read_text(encoding="utf-8")
    anchor = "\t\tvar fragment=window.location.hash\n"
    assert src.count(anchor) == 1
    hook = f"""\t\tvar measurements={json.dumps(ROUTES)}
\t\tif fragment.begins_with("#profile-") and measurements.has(fragment.substr(9)):
\t\t\tprofile_view.call_deferred(fragment.substr(9),measurements[fragment.substr(9)])
\t\t\treturn
"""
    main.write_text(src.replace(anchor, anchor + hook) + "\n" +
                    Path(__file__).with_name("profile_view.gd.inc").read_text(encoding="utf-8"),
                    encoding="utf-8")
    with (output / "export.log").open("w", encoding="utf-8") as log:
        for args in [["--import"], ["--export-release", "Web", str(site / "index.html")]]:
            subprocess.run([godot, "--headless", "--path", str(game), *args], check=True, stdout=log, stderr=log)
    if "ERROR:" in (output / "export.log").read_text(encoding="utf-8", errors="ignore"):
        raise RuntimeError(f"See {output / 'export.log'}")


class Quiet(SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/favicon.ico":
            self.send_response(204)
            self.end_headers()
            return
        super().do_GET()

    def log_message(self, *args):
        pass


def measure(pw, output, route, run, w, h):
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Quiet, directory=str(output)))
    Thread(target=server.serve_forever, daemon=True).start()
    browser = pw.chromium.launch(channel="chromium", args=["--enable-gpu"] +
                                (["--use-angle=d3d11"] if os.name == "nt" else []))
    try:
        page = browser.new_page(viewport={"width": w, "height": h}, device_scale_factor=1)
        errors = []
        samples = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        def console(msg):
            if msg.type == "error" or "SCRIPT ERROR:" in msg.text or "EW PROFILE FAILED" in msg.text:
                errors.append(msg.text)
            if msg.text.startswith("EW PROFILE {"):
                samples.append(json.loads(msg.text.removeprefix("EW PROFILE ")))
        page.on("console", console)
        page.goto(f"http://127.0.0.1:{server.server_port}/GG/#profile-{route}")
        for _ in range(1500):
            if errors or samples:
                break
            page.wait_for_timeout(100)
        if not samples or errors:
            raise RuntimeError((route, errors))
        result = samples[0]
        system = browser.new_browser_cdp_session()
        result["gpu"] = system.send("SystemInfo.getInfo")["gpu"]["auxAttributes"].get("glRenderer", "")
        result["browser"] = browser.version
        try:
            import psutil
            processes = system.send("SystemInfo.getProcessInfo")["processInfo"]
            result["renderer_rss"] = max(psutil.Process(int(e["id"])).memory_info().rss
                                         for e in processes if e["type"] == "renderer")
        except ImportError:
            pass
        if run == 1:
            page.screenshot(path=output / (route + ".png"))
        (output / f"{route}-{run}.json").write_text(json.dumps(result), encoding="utf-8")
        ms = result["ms"]
        median = statistics.median
        print(output.name, route, run, f"{1000 / statistics.mean(ms):.2f} FPS",
              "p50/p95", round(median(ms), 2), round(sorted(ms)[ceil(.95 * len(ms)) - 1], 2),
              "draws", median(result["calls"]), "primitives", median(result["primitives"]),
              "agents", median(result["agents"]), "queue peak", max(result["queued"]),
              "RSS MiB", round(result.get("renderer_rss", 0) / 2**20), flush=True)
    finally:
        browser.close()
        server.shutdown()
        server.server_close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.getenv("GODOT", "godot"))
    parser.add_argument("--source", type=Path, default=Path("."))
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--rounds", type=int, default=3)
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--reuse", action="store_true")
    parser.add_argument("--compare", type=Path)
    parser.add_argument("--routes", nargs="+", choices=ROUTES, default=list(ROUTES))
    parser.add_argument("--width", type=int, default=999)
    parser.add_argument("--height", type=int, default=828)
    args = parser.parse_args()
    dirs = [args.out.resolve()]
    if not args.reuse:
        export_profile(args.godot, dirs[0], args.source)
    if args.compare:
        dirs.append(args.compare.resolve())
    with sync_playwright() as pw:
        for iteration in range(args.start, args.start + args.rounds):
            for route in args.routes:
                for folder in (dirs if iteration % 2 else dirs[::-1]):
                    measure(pw, folder, route, iteration, args.width, args.height)
