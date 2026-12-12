"""Smoke-test exported files on a nested path, without COOP/COEP headers."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from tempfile import TemporaryDirectory
from pathlib import Path
from playwright.sync_api import sync_playwright
import os, shutil

with TemporaryDirectory() as tmp, sync_playwright() as p:
    (Path(tmp)/'GG').symlink_to(Path('site').resolve(),target_is_directory=True)
    server=ThreadingHTTPServer(('127.0.0.1',0),partial(SimpleHTTPRequestHandler,directory=tmp))
    Thread(target=server.serve_forever,daemon=True).start()
    def chromium():
        return p.chromium.launch(executable_path=os.getenv('BROWSER_BIN') or shutil.which('google-chrome'),
                                 args=['--disable-dev-shm-usage','--enable-unsafe-swiftshader','--use-angle=swiftshader'])
    browser=chromium()
    page=browser.new_page(viewport={'width':960,'height':640})
    errors=[]
    logs=[]
    def log(m):
        print(m.text,flush=True)
        logs.append(m.text)
        if m.type=='error' or 'SCRIPT ERROR:' in m.text: errors.append(m.text)
    def observe(page):
        page.on('console',log)
        page.on('pageerror',lambda e:errors.append(str(e)))
        page.on('response',lambda r:errors.append(r.url) if r.status>=400 else None)
        page.on('requestfailed',lambda r:errors.append(f'{r.failure}: {r.url}'))
    observe(page)
    def expect(prefix):
        for _ in range(300):
            if any(m.startswith(prefix) for m in logs): return
            page.wait_for_timeout(200)
        raise RuntimeError(prefix,errors)
    page.goto(f'http://127.0.0.1:{server.server_port}/GG/')
    expect('EW MAP')
    page.wait_for_timeout(700)
    page.mouse.click(165,220)
    expect('EW WORLD')
    page.keyboard.press('v')
    expect('EW VIEW true')
    page.keyboard.press('f')
    expect('EW FLY true')
    logs.clear()
    page.keyboard.press('m')
    expect('EW MAP')
    page.wait_for_timeout(700)
    logs.clear()
    page.mouse.click(85,330)
    page.wait_for_timeout(400)
    page.mouse.click(165,220)
    expect('EW ENTER (-1116.')
    expect('EW WORLD')
    assert not errors,errors
    page.context.close()
    browser.close()
    # Full browser restarts release WebGL memory between kilometer-wide districts.
    # An isolated renderer exit may retry once; application errors never retry.
    def inspect_route(route,prefix,screenshot=None):
        global browser,page
        for attempt in range(2):
            logs.clear()
            errors.clear()
            browser=chromium()
            try:
                page=browser.new_page(viewport={'width':800,'height':540})
                observe(page)
                page.goto(f'http://127.0.0.1:{server.server_port}/GG/#{route}')
                expect(prefix)
                expect('EW WORLD')
                if screenshot:
                    page.wait_for_timeout(900)
                    page.screenshot(path=screenshot)
                assert not errors,(route,errors)
                return
            except Exception as exc:
                if errors or attempt or 'Page crashed' not in str(exc):
                    raise
                print(f'Retrying {route}: Chromium renderer exited',flush=True)
            finally:
                browser.close()

    for route,prefix,screenshot_var in [
        ('korsakova', 'EW ENTER (-1139.', 'KORSAKOVA_SCREENSHOT'),
        ('khachaturyana12', 'EW ENTER (-151', 'KHACHATURYANA_SCREENSHOT'),
        ('park', 'EW ENTER (-1191.', 'PARK_SCREENSHOT'),
        ('playground', 'EW ENTER (-128', 'PLAYGROUND_SCREENSHOT'),
        ('kargopolskaya', 'EW ENTER (-174', 'KARGOPOLSKAYA_SCREENSHOT'),
        ('kargopolskaya11', 'EW ENTER (-1767.', 'KARGOPOLSKAYA11_SCREENSHOT'),
        ('chapel', 'EW ENTER (-94', 'CHAPEL_SCREENSHOT'),
        ('grechaninov', 'EW ENTER (-927.', 'SCHOOL_SCREENSHOT'),
        ('school962', 'EW ENTER (-1959.', 'SCHOOL962_SCREENSHOT'),
        ('pestelya5', 'EW ENTER (-394.', 'PESTELYA5_SCREENSHOT'),
        ('pestelya9', 'EW ENTER (-455.', 'PESTELYA9_SCREENSHOT'),
        ('dek26', 'EW ENTER (-686.', 'DEKABRISTOV26_SCREENSHOT'),
        ('workout', 'EW ENTER (-1263.', 'WORKOUT_SCREENSHOT'),
        ('vvs', 'EW ENTER (-98', 'VVS_SCREENSHOT'),
        ('fortmetro', 'EW ENTER (-1017.', 'FORT_METRO_SCREENSHOT'),
        ('mall', 'EW FORT ENTER 0 floor 1', 'FORT_INSIDE_SCREENSHOT'),
        ('foodcourt', 'EW FORT ENTER 0 floor 2', 'FOODCOURT_SCREENSHOT'),
        ('gym', 'EW ENTER (-120', 'GYM_SCREENSHOT'),
        ('sann17', 'EW ENTER (-1195.', 'SANNIKOVA_GREEN_SCREENSHOT'),
        ('severnygreen', 'EW ENTER (-929.', 'SEVERNY_GREEN_SCREENSHOT'),
        ('biplane', 'EW PLANE on', 'PLANE_SCREENSHOT'),
    ]:
        inspect_route(route,prefix,os.getenv(screenshot_var))
    server.shutdown()
