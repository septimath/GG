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
    browser=p.chromium.launch(executable_path=os.getenv('BROWSER_BIN') or shutil.which('google-chrome'),
                              args=['--enable-unsafe-swiftshader','--use-angle=swiftshader'])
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
    expect('EW ENTER (-104')
    expect('EW WORLD')
    assert not errors,errors
    page.context.close()
    # Test the deep link as a new visitor, with no inherited canvas, cache or audio session.
    # Changing just the hash in the first tab kept the previous scene alive until reload.
    logs.clear()
    page=browser.new_page(viewport={'width':960,'height':640})
    observe(page)
    page.goto(f'http://127.0.0.1:{server.server_port}/GG/#korsakova')
    expect('EW ENTER (-1139.')
    expect('EW WORLD')
    if screenshot := os.getenv('KORSAKOVA_SCREENSHOT'):
        page.wait_for_timeout(1200)
        page.screenshot(path=screenshot)
    assert not errors,errors
    browser.close()
    server.shutdown()
