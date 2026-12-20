"""Measure an unmodified OTRADES web export, without injecting Godot code.

Example: python scripts/measure_release.py --site site --revision SHA --out build/measure
Pass --browser /path/to/chrome for an existing installation. Default rendering is
SwiftShader for reproducible cloud comparisons, NOT a prediction for a real GPU.
Use --gpu native on the target PC and inspect the recorded renderer.
"""
import argparse
import json
import math
import os
import statistics
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from playwright.sync_api import sync_playwright


def summarise(samples):
    ordered = sorted(samples)
    n = len(ordered)
    if n < 2 or ordered[0] <= 0:
        raise ValueError("invalid frame sample")
    return {
        "frames": n, "fps": 1000 / statistics.mean(ordered),
        "p50_ms": statistics.median(ordered), "p95_ms": ordered[math.ceil(.95 * n)-1],
        # Mean of slowest 1% frame times, not the average of instantaneous FPS.
        "one_percent_low_fps": 1000 / statistics.mean(ordered[-math.ceil(.01 * n):]),
    }


class Serve(SimpleHTTPRequestHandler):
    def do_GET(self):
        # Do not require Windows symlink privileges or write beside the release.
        if not self.path.startswith("/GG/"):
            self.send_error(404)
            return
        self.path = self.path[3:]
        super().do_GET()

    def log_message(self, *args):
        pass


def run(site, out, revision, routes, width, height, rounds, frames, binary, gpu, timeout, preset=None):
    site, out = site.resolve(), out.resolve()
    out.mkdir(exist_ok=True, parents=True)
    # Serve the files at the same /GG/ base as Pages, without touching the source.
    with sync_playwright() as p:
        with ThreadingHTTPServer(("127.0.0.1", 0), partial(Serve, directory=str(site))) as http:
            Thread(target=http.serve_forever, daemon=True).start()
            try:
                for route in routes:
                    if not route or not route.isascii() or not all(c.isalnum() or c == "-" for c in route):
                        raise ValueError(f"invalid route: {route}")
                for i in range(rounds):
                    for route in routes:
                        args = ["--disable-dev-shm-usage", "--disable-renderer-backgrounding"]
                        if gpu == "software":
                            args += ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
                        browser = p.chromium.launch(executable_path=binary, args=args)
                        try:
                            page = browser.new_page(viewport={"width": width,"height": height},
                                                    device_scale_factor=1, service_workers="block")
                            errors, log = [], []
                            def record(msg):
                                if msg.type == "error" or "SCRIPT ERROR" in msg.text:
                                    errors.append(msg.text)
                                if msg.text.startswith("EW "):
                                    log.append(msg.text)
                            page.on("console", record)
                            page.on("pageerror", lambda e: errors.append(str(e)))
                            page.on("response", lambda r: errors.append(f"{r.status} {r.url}") if r.status >= 400 else None)
                            page.on("requestfailed", lambda r: errors.append(f"{r.failure} {r.url}"))
                            began = time.monotonic()
                            print(f"Opening {route}, round {i+1}, {width}×{height}", flush=True)
                            page.goto(f"http://127.0.0.1:{http.server_port}/GG/#{route}", timeout=timeout*1000)
                            if page.locator("#identity").count():
                                page.locator("#player-name").fill("Player")
                                page.locator("#identity button").click()
                            got_rev = page.locator('meta[name="earthwalk-revision"]').get_attribute("content")
                            if got_rev != revision:
                                raise ValueError(f"expected {revision}, got {got_rev}")
                            while time.monotonic()-began < timeout and not errors and not any(x.startswith("EW WORLD ") for x in log):
                                page.wait_for_timeout(100)
                            if errors or not any(x.startswith("EW WORLD ") for x in log):
                                raise RuntimeError((route, errors, log[-12:]))
                            world_log=next(x for x in log if x.startswith("EW WORLD "))
                            loaded = time.monotonic()-began
                            print(world_log, f"browser navigation + startup: {loaded:.1f}s", flush=True)
                            if preset is not None:
                                log.clear()
                                page.keyboard.press(str(preset+1))
                                limit=time.monotonic()+timeout
                                while time.monotonic()<limit and not errors and not any(x.startswith(f"EW SETTINGS quality {preset}") for x in log):
                                    page.wait_for_timeout(100)
                                if errors or not any(x.startswith(f"EW SETTINGS quality {preset}") for x in log):
                                    raise RuntimeError(("preset did not apply",preset,errors,log[-12:]))
                            # The shipping game is unmodified. rAF intervals measure presented
                            # browser frames, not simulation steps. Skip 90 warmup frames.
                            # Do not open F3 or force a scene/preset change during measurement.
                            page.set_default_timeout(timeout*1000)
                            collect = """async ([n,limit]) => Promise.race([(async()=>{
                              const next=()=>new Promise(requestAnimationFrame);
                              for(let i=0;i<90;i++) await next();
                              let last=await next(); const ms=[];
                              for(let i=0;i<n;i++){let now=await next(); ms.push(now-last);last=now;}
                              return ms
                            })(), new Promise((_,reject)=>setTimeout(()=>reject(new Error("frame sample timed out")),limit))])"""
                            ms = page.evaluate(collect, [frames,timeout*1000])
                            gpu_info = browser.new_browser_cdp_session().send("SystemInfo.getInfo")["gpu"]
                            renderer = gpu_info["auxAttributes"].get("glRenderer","")
                            result = {"revision": got_rev,"route":route,"round":i+1,
                                      "browser": browser.version, "renderer": renderer,
                                      "viewport":[width,height],"dpr":1,"gpu_mode":gpu,
                                      "cold_seconds": loaded, "world_log": world_log, "preset":preset if preset is not None else "default",
                                      "engine_bench":next((x for x in log if x.startswith("EW BENCH ")),None),
                                      "raf_intervals_ms":ms, **summarise(ms)}
                            if errors:
                                raise RuntimeError(errors)
                            path = out/(f"{route}-q{preset}-{i+1}" if preset is not None else f"{route}-{i+1}")
                            if i == 0: page.screenshot(path=path.with_suffix(".png"))
                            path.with_suffix(".json").write_text(json.dumps(result,ensure_ascii=False,indent=1)+"\n", encoding="utf-8")
                            print(route,i+1,f'{result["fps"]:.2f} FPS; {result["p95_ms"]:.2f} ms P95; 1% low {result["one_percent_low_fps"]:.2f}',renderer,flush=True)
                        finally:
                            browser.close()
            finally:
                http.shutdown()


if __name__ == "__main__":
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--site", type=Path, required=True)
    cli.add_argument("--out", type=Path, required=True)
    cli.add_argument("--revision", required=True)
    cli.add_argument("--routes", nargs="+", default=["bench","khachaturyana12-bench","severnygreen"])
    cli.add_argument("--rounds", type=int, default=2)
    cli.add_argument("--frames", type=int, default=120)
    cli.add_argument("--width", type=int, default=800)
    cli.add_argument("--height", type=int, default=540)
    cli.add_argument("--timeout", type=int, default=180)
    cli.add_argument("--browser", default=os.getenv("BROWSER_BIN"))
    cli.add_argument("--preset", choices=range(4), type=int, help="0 economy, 1 balanced, 2 high, 3 ultra; omit for default")
    cli.add_argument("--gpu", choices=["software","native"], default="software")
    a=cli.parse_args()
    if min(a.width,a.height,a.frames,a.rounds,a.timeout)<1 or a.frames<2: cli.error("invalid sample size")
    run(a.site,a.out,a.revision,a.routes,a.width,a.height,a.rounds,a.frames,a.browser,a.gpu,a.timeout,a.preset)
