"""Deterministic WebGL route replays in an isolated copy of the game.

Use Python 3.12, Playwright 1.58, GODOT and BROWSER_BIN (full Chromium).
Run from repo root after city.py. --compare can take multiple previously built folders.
"""

import argparse
import json
import os
import shutil
import statistics
import subprocess
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from math import ceil
from pathlib import Path
from threading import Thread

from playwright.sync_api import sync_playwright


def export(godot, out, source):
    game = out / "sample"
    site = out / "GG"
    game.mkdir(parents=True, exist_ok=False)
    site.mkdir(parents=True, exist_ok=True)
    shutil.copytree(
        source / "game",
        game,
        dirs_exist_ok=True,
        ignore=shutil.ignore_patterns(".godot"),
    )
    main = game / "main.gd"
    s = main.read_text(encoding="utf8")

    def patch(before, after):
        nonlocal s
        assert s.count(before) == 1, before
        s = s.replace(before, after)

    start = "\t\tvar fragment=window.location.hash\n"
    patch(
        start,
        start
        + """		if fragment.begins_with("#trace-"):
			_bench_begin.call_deferred(fragment.substr(7))
			return
""",
    )
    patch(
        "func _process(delta):\n",
        """func _process(delta):
	_bench_step()
	if _bench_stage==3: return
	if _bench_route!="": delta=1./30.
	_trace_process(delta)
	_bench_end()

func _trace_process(delta):
""",
    )
    patch(
        "\t\tcity.update_area(p,plane.stream_lead())",
        "\t\tvar t_load:=Time.get_ticks_usec()\n\t\tcity.update_area(p,plane.stream_lead())",
    )
    needle = "\t\tcity.pump(9800 if photo_loading else 4200)"
    patch(needle, needle + "\n\t\t_bench_stream=Time.get_ticks_usec()-t_load")
    patch(
        "\t\telse: traffic.tick(p,dt)",
        """		else:
			var t_actors:=Time.get_ticks_usec()
			traffic.tick(p,dt)
			# When crossing many cells, replace out-of-range extras at once to
			# hold the measured population at 25 + 25 across the three variants.
			if _bench_stage==2 and traffic.agents.size()<50:
				var people:=0
				for a in traffic.agents: people+=int(a.kind)
				for k in 2:
					var needed:int=25-(people if k else traffic.agents.size()-people)
					var goal:int=traffic.agents.size()+maxi(needed,0)
					for i in 24:
						if traffic.agents.size()>=goal: break
						traffic.create(p,k)
			_bench_actor=Time.get_ticks_usec()-t_actors""",
    )
    main.write_text(
        s
        + "\n"
        + Path(__file__).with_name("drive_trace.gd.inc").read_text(encoding="utf8"),
        encoding="utf8",
    )
    with (out / "export.log").open("w", encoding="utf8") as f:
        for command in [
            ["--import"],
            ["--export-release", "Web", str(site / "index.html")],
        ]:
            subprocess.run(
                [godot, "--headless", "--path", str(game), *command],
                stdout=f,
                stderr=f,
                check=True,
            )
    if "ERROR:" in (out / "export.log").read_text(encoding="utf8", errors="replace"):
        raise RuntimeError(out / "export.log")
    print("Exported", out, flush=True)


class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        if self.path == "/favicon.ico":
            self.send_response(204)
            self.end_headers()
            return
        super().do_GET()


def p95(data):
    return sorted(data)[ceil(len(data) * 0.95) - 1]


def describe(r):
    ms, calls, tris, queue, agents, cells, cpu, pump, actors = zip(*r["frames"])
    med = statistics.median
    return (
        f"fps {1000 / statistics.mean(ms):.2f} p50 {med(ms):.2f} p95 {p95(ms):.2f} "
        f"calls {med(calls)} tris {int(med(tris))} actors {min(agents)}-{max(agents)} "
        f"cpu-us {med(cpu):.0f}/{p95(cpu)} load-us {p95(pump)}/{max(pump)} npc-us {med(actors):.0f} "
        f"queued {max(queue)} near/full {r['ready_ms']}/{r['full_ms']}"
    )


def measure(pw, out, route, run, args):
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Quiet, directory=str(out)))
    Thread(target=server.serve_forever, daemon=True).start()
    flags = ["--enable-gpu"] + (["--use-angle=d3d11"] if os.name == "nt" else [])
    if args.uncapped:
        flags += ["--disable-frame-rate-limit", "--disable-gpu-vsync"]
    opts = {"args": flags}
    if os.getenv("BROWSER_BIN"):
        opts["executable_path"] = os.environ["BROWSER_BIN"]
    else:
        opts["channel"] = "chromium"
    browser = pw.chromium.launch(**opts)
    label = (
        route.replace("/", "-")
        + ("-gpu" if args.gpu else "")
        + ("-free" if args.uncapped else "")
    )
    filename = out / f"{label}-{run}.json"
    try:
        page = browser.new_page(
            viewport={"width": args.width, "height": args.height}, device_scale_factor=1
        )
        errors = []
        results = []
        timeline = []
        first = []
        if args.gpu:
            page.add_init_script(path=str(Path(__file__).with_name("webgl_time.js")))
        page.on("pageerror", lambda e: errors.append(str(e)))
        start = time.perf_counter()

        def console(m):
            s = m.text
            if m.type == "error" or "SCRIPT ERROR:" in s or "TRACE FAILURE" in s:
                errors.append(s[:600])
            if s.startswith("TRACE FIRST "):
                first.append(json.loads(s.removeprefix("TRACE FIRST ")))
            elif s.startswith("TRACE DATA "):
                results.append(json.loads(s.removeprefix("TRACE DATA ")))
            elif s.startswith(("TRACE ", "EW WORLD", "EW MAP")):
                timeline.append([round((time.perf_counter() - start) * 1000), s])
                if args.verbose:
                    print(out.name, route, *timeline[-1], flush=True)

        page.on("console", console)
        page.goto(
            f"http://127.0.0.1:{server.server_port}/GG/#trace-{route}", timeout=180000
        )
        while not results and not errors and time.perf_counter() - start < 300:
            page.wait_for_timeout(100)
        if errors or not results:
            raise RuntimeError((out.name, label, errors, timeline))
        r = results[0]
        assert (
            len(first) == 1
            and first[0]["settings"] == r["settings"]
            and first[0]["camera"] == r["camera"]
        )
        for take in (first[0], r):
            assert len(take["frames"]) == 240 and all(
                row[4] == 50 for row in take["frames"]
            )
        r["first"] = first[0]
        r.update(
            timeline=timeline,
            browser=browser.version,
            flags=flags,
            dpr=page.evaluate("devicePixelRatio"),
        )
        gpu = browser.new_browser_cdp_session().send("SystemInfo.getInfo")["gpu"]
        r["gpu"] = gpu["auxAttributes"].get("glRenderer", "")
        if args.gpu:
            r["diagnostic"] = page.evaluate("window.__report()")
            assert r["diagnostic"]["frames"], "No WebGL frames captured"
        filename.write_text(json.dumps(r, ensure_ascii=False), encoding="utf8")
        if run == 1 or args.shots:
            page.screenshot(path=out / f"{label}.png", timeout=45000)
        print(out.name, label, run, "first", describe(r["first"]), flush=True)
        print(out.name, label, run, "warm", describe(r), flush=True)
    finally:
        browser.close()
        server.shutdown()
        server.server_close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.getenv("GODOT", "godot"))
    parser.add_argument("--source", type=Path, default=Path("."))
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--reuse", action="store_true")
    parser.add_argument(
        "--gpu", action="store_true", help="Separate instrumented pass only"
    )
    parser.add_argument("--shots", action="store_true")
    parser.add_argument("--uncapped", action="store_true")
    parser.add_argument("--verbose", action="store_true")
    parser.add_argument("--compare", type=Path, nargs="*", default=[])
    parser.add_argument("--rounds", type=int, default=3)
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--routes", nargs="+", default=["walk", "fort", "jet"])
    parser.add_argument("--width", type=int, default=1920)
    parser.add_argument("--height", type=int, default=1080)
    args = parser.parse_args()
    dirs = [args.out.resolve(), *[p.resolve() for p in args.compare]]
    if not args.reuse:
        export(args.godot, dirs[0], args.source)
    with sync_playwright() as pw:
        for run in range(args.start, args.start + args.rounds):
            for route in args.routes:
                index = (run - 1) % len(dirs)
                for out in dirs[index:] + dirs[:index]:
                    measure(pw, out, route, run, args)
