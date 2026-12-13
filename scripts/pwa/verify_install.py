"""Check Chrome installability, scope, and network-first starts.

Run after the regular Godot Web export: python scripts/pwa/verify_install.py
Set BROWSER_BIN to use a particular Chromium binary.
"""
import functools
import json
import os
import re
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import shutil
import socket
from tempfile import TemporaryDirectory
from threading import Event, Thread
from urllib.parse import urljoin

from playwright.sync_api import Error, sync_playwright

site = Path('site')
with TemporaryDirectory() as tmp, sync_playwright() as pw:
    root = Path(tmp) / 'GG'
    root.mkdir()
    # The start document is mutable for the update test; hard-link nothing that
    # the test modifies. Large read-only build artifacts need not be copied.
    for asset in site.iterdir():
        if asset.name == 'index.html':
            shutil.copyfile(asset, root / asset.name)
        else:
            (root / asset.name).symlink_to(asset.resolve(), target_is_directory=asset.is_dir())
    index = root / 'index.html'
    network_down = Event()

    class TestHandler(SimpleHTTPRequestHandler):
        def do_GET(self):
            if network_down.is_set():
                # Also drop requests on sockets Chrome opened speculatively
                # before the outage, not only new connections.
                self.close_connection = True
                self.connection.shutdown(socket.SHUT_RDWR)
                return
            super().do_GET()

    server = ThreadingHTTPServer(('127.0.0.1', 0),
        functools.partial(TestHandler, directory=tmp))
    Thread(target=server.serve_forever, daemon=True).start()
    origin = f'http://127.0.0.1:{server.server_port}'
    web = origin + '/GG/'
    # A regular temporary Chrome profile is required: new_context() is
    # off the record in full Chrome, where installing an app is disallowed.
    context = pw.chromium.launch_persistent_context(
        str(Path(tmp) / 'profile'),
        executable_path=os.getenv('BROWSER_BIN') or shutil.which('google-chrome'),
        args=['--enable-unsafe-swiftshader', '--use-angle=swiftshader'])
    try:
        page = context.pages[0]
        page.goto(web)
        page.wait_for_function('!!navigator.serviceWorker.controller', timeout=45000)
        assert page.locator('canvas').evaluate("el => getComputedStyle(el).touchAction") == 'none'
        assert page.locator('body').evaluate("el => getComputedStyle(el).touchAction") == 'auto'
        session = context.new_cdp_session(page)
        manifest = session.send('Page.getAppManifest')
        assert not manifest.get('errors'), manifest
        config = json.loads(manifest['data'])
        assert config['name'] == 'OTRADES' and config['display'] == 'standalone', config
        assert urljoin(manifest['url'], config['start_url']) == web
        assert urljoin(manifest['url'], config['scope']) == web
        assert urljoin(origin, config['id']) == web
        assert page.evaluate('navigator.serviceWorker.ready.then(x => x.scope)') == web
        icons = page.evaluate("""async paths => Promise.all(paths.map(async path => {
            const image = new Image(); image.src = path; await image.decode();
            return image.naturalWidth+'x'+image.naturalHeight;
        }))""", [i['src'] for i in config['icons']])
        assert icons == [i['sizes'] for i in config['icons']], icons
        assert any(i['purpose'] == 'maskable' for i in config['icons'])
        installability = session.send('Page.getInstallabilityErrors')
        assert not installability['installabilityErrors'], installability
        changed = re.sub(r'<title>[^<]*</title>', '<title>OTRADES update test</title>', index.read_text())
        index.write_text(changed)
        page.reload(wait_until='domcontentloaded')
        assert page.title() == 'OTRADES update test', 'Service worker pinned older HTML'
        assert not page.evaluate('caches.keys().then(x => x.length)'), 'App cached game assets'
        # Simulate a transport failure for the worker itself. Stopping the
        # listener alone still allows accepted preconnect sockets to serve.
        network_down.set()
        offline = context.new_page()
        response = offline.goto(web + '?pwa-offline=1', wait_until='domcontentloaded')
        assert response is not None and response.from_service_worker, response
        offline.get_by_text('Нет подключения.', exact=False).wait_for()
        try:
            page.goto(origin + '/another-project/')
        except Error as exc:
            assert 'net::ERR' in str(exc), exc
        else:
            raise AssertionError('OTRADES intercepted an out-of-scope navigation')
        print('OTRADES CHROMIUM PWA OK: installability, icons, scope, update, offline fallback')
    finally:
        context.close()
        server.shutdown()
        server.server_close()
