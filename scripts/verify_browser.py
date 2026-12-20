"""Smoke-test exported files on a nested path, without COOP/COEP headers."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from tempfile import TemporaryDirectory
from pathlib import Path
from playwright.sync_api import sync_playwright
import argparse, os, re, shutil

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--quick', action='store_true',
                    help='keep the full menu/map smoke plus representative outdoors and FORT routes')
args = parser.parse_args()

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
    page.locator("#player-name").fill("Player")
    page.locator("#identity button").click()
    expect('EW MAP')
    revision=page.locator('meta[name="earthwalk-revision"]').get_attribute('content')
    assert revision==page.evaluate("window.EW_BUILD_REVISION") and (Path('site')/f'ew-{revision}.js').is_file()
    expect('EW MODE MENU')
    page.wait_for_timeout(500)
    page.mouse.click(320,399)
    expect('EW MODE SINGLE')
    page.wait_for_timeout(400)
    page.mouse.click(165,200)
    expect('EW WORLD')
    if args.quick:
        # Test default startup first; use the light preset for subsequent
        # controls on a software renderer, not for a performance comparison.
        page.keyboard.press('1')
        expect('EW SETTINGS quality 0')
    page.keyboard.press('F2')
    expect('EW SETTINGS MENU true')
    page.keyboard.press('F2')
    expect('EW SETTINGS MENU false')
    page.keyboard.press('v')
    expect('EW VIEW true')
    page.keyboard.press('f')
    expect('EW FLY true')
    logs.clear()
    page.keyboard.press('m')
    expect('EW MAP')
    page.wait_for_timeout(700)
    page.mouse.click(85,310)
    page.keyboard.press('m')
    expect('EW RESUME')
    page.keyboard.press('f')
    expect('EW FLY false')
    page.keyboard.press('v')
    expect('EW VIEW false')
    assert not any(line.startswith(('EW ENTER', 'EW WORLD')) for line in logs)
    logs.clear()
    page.keyboard.press('m')
    expect('EW MAP')
    page.wait_for_timeout(400)
    logs.clear()
    page.mouse.click(85,310)
    page.wait_for_timeout(400)
    # In the paused map, left resumes the walk; right starts at the new pin.
    page.mouse.click(250,197)
    expect('EW ENTER (-1116.')
    expect('EW WORLD')
    assert not errors,errors
    page.context.close()
    browser.close()
    # Full browser restarts release WebGL memory between kilometer-wide districts.
    # An isolated renderer exit may retry once; application errors never retry.
    def inspect_route(route,prefix,screenshot=None,exercise=None):
        global browser,page
        for attempt in range(2):
            logs.clear()
            errors.clear()
            browser=chromium()
            try:
                size={'width':640,'height':400} if exercise else {'width':800,'height':540}
                page=browser.new_page(viewport=size)
                observe(page)
                page.goto(f'http://127.0.0.1:{server.server_port}/GG/#{route}')
                page.locator("#player-name").fill("Player")
                page.locator("#identity button").click()
                expect(prefix)
                expect('EW WORLD')
                if exercise:
                    exercise()
                if screenshot:
                    page.wait_for_timeout(900)
                    page.screenshot(path=screenshot)
                assert not errors,(route,errors)
                return
            except Exception as exc:
                if errors or attempt or not any(m in str(exc) for m in ('Page crashed','Target crashed')):
                    raise
                print(f'Retrying {route}: Chromium renderer exited',flush=True)
            finally:
                browser.close()

    def fly_from_walk():
        # B opens the aircraft picker; only confirmation transfers to a pad.
        page.keyboard.press('b')
        expect('EW TRANSPORT PICKER air')
        page.keyboard.press('Escape')
        expect('EW TRANSPORT CANCEL air')
        assert not any(line.startswith('EW PLANE on') for line in logs)
        page.keyboard.press('b')
        page.keyboard.press('Enter')
        expect('EW PLANE on')
        expect('EW PAD 0 ')
        # Use the economy preset only for the long airborne WebGL smoke test
        # on a software renderer. Input and flight dynamics are unchanged.
        page.keyboard.press('1')
        page.keyboard.press('F3')

        def sample(predicate):
            for _ in range(400):
                if errors:
                    break
                matches=[re.search(r'Тангаж\s+([+-]?[0-9.]+)°.*Над землёй\s+([0-9.]+)',line)
                         for line in logs if line.startswith('EW STATS')]
                if any(m and predicate(*map(float,m.groups())) for m in matches):
                    return
                page.wait_for_timeout(200)
            raise AssertionError(('flight telemetry not reached',logs[-15:],errors))

        # L no longer moves a grounded plane to a scripted approach:
        # depart normally and test both pitch keys before real road assistance.
        logs.clear()
        page.keyboard.down('w')
        try:
            expect('EW PLANE airborne')
            sample(lambda pitch,height: height>=43)
        finally:
            page.keyboard.up('w')
        for key,sign in [('ArrowDown',1),('ArrowUp',-1)]:
            page.keyboard.press('x')
            logs.clear()
            sample(lambda pitch,height: abs(pitch)<0.25 and height>=20)
            logs.clear()
            page.keyboard.down(key)
            try:
                sample(lambda pitch,height: pitch*sign>=8 and height>=8)
            finally:
                page.keyboard.up(key)
        page.keyboard.press('x')
        logs.clear()
        page.keyboard.press('l')
        expect('EW ROAD approach')
        # Approach can span several city chunks; no world reinitialization.
        for _ in range(1150):
            if errors or any(x.startswith('EW ROAD landed') for x in logs): break
            if any(x.startswith(('EW ROAD cancel','EW PLANE crash')) for x in logs):
                break
            page.wait_for_timeout(200)
        assert any(x.startswith('EW ROAD landed') for x in logs),(logs[-22:],errors)
        assert not any(x.startswith(('EW WORLD','EW PLANE approach')) for x in logs)
        logs.clear()
        page.keyboard.press('e')
        expect('EW PLANE off')
        page.keyboard.press('e')
        expect('EW PLANE on parked')
        assert not any(x.startswith(('EW WORLD','EW ENTER')) for x in logs)
        print('EW WEB ROAD LANDING OK',flush=True)

    def test_jet_boost():
        page.keyboard.press('1')
        page.keyboard.press('F3')

        def sample(predicate):
            for _ in range(380):
                if errors: break
                for line in logs:
                    if not line.startswith('EW STATS'): continue
                    m = re.search(r'Над землёй\s+([0-9.]+).*Скорость\s+([0-9]+) км/ч.*Форсаж\s+([0-9]+)%',line)
                    if m and predicate(*map(float,m.groups())): return
                page.wait_for_timeout(200)
            raise AssertionError(('jet telemetry not reached', logs[-12:], errors))

        page.keyboard.down('w')
        try:
            expect('EW PLANE airborne')
            sample(lambda height,speed,boost: height>=112 and speed>=160 and boost==0)
        finally:
            page.keyboard.up('w')
        # This runway faces the district edge. Turn east while accelerating.
        page.keyboard.press('x')
        logs.clear()
        page.keyboard.down('q')
        page.keyboard.down('Shift')
        try:
            sample(lambda height,speed,boost: height>=80 and speed>=1020 and boost==100)
            if shot:=os.getenv('JET_BOOST_SCREENSHOT'):
                page.screenshot(path=shot)
        finally:
            page.keyboard.up('Shift')
            page.keyboard.up('q')
        logs.clear()
        sample(lambda height,speed,boost: height>=60 and 600<speed<1000 and boost==0)
        page.keyboard.press('e')
        expect('EW PLANE off')
        assert not any(x.startswith('EW ENTER') for x in logs)
        print('EW WEB JET BOOST OK',flush=True)

    routes = [
        ('vdnh', 'EW ENTER (1142.', 'VDNH_GATE_SCREENSHOT'),
        ('vdnh-center', 'EW ENTER (897.', 'VDNH_CENTER_SCREENSHOT'),
        ('vdnh-fountain', 'EW ENTER (691.', 'VDNH_FOUNTAIN_SCREENSHOT'),
        ('ostankino', 'EW ENTER (-900.', 'OSTANKINO_SCREENSHOT'),
        ('dormition', 'EW ENTER (112.', 'DORMITION_SCREENSHOT'),
        ('greenpark', 'EW ENTER (376.', 'GREENPARK_SCREENSHOT'),
        ('greenpark-35', 'EW ENTER (333.', 'GREENPARK_35_SCREENSHOT'),
        ('greenpark-relief', 'EW ENTER (166.33', 'GREENPARK_RELIEF_SCREENSHOT'),
        ('greenpark-court', 'EW ENTER (152.2', 'GREENPARK_COURT_SCREENSHOT'),
        ('greenpark-fountain', 'EW ENTER (167.', 'GREENPARK_FOUNTAIN_SCREENSHOT'),
        ('greenpark-boulevard', 'EW ENTER (191.', 'GREENPARK_BOULEVARD_SCREENSHOT'),
        ('korsakova', 'EW ENTER (-1139.', 'KORSAKOVA_SCREENSHOT'),
        ('pyaterochka7', 'EW ENTER (-1629.5', 'PYATEROCHKA7_SCREENSHOT'),
        ('khachaturyana12', 'EW ENTER (-151', 'KHACHATURYANA_SCREENSHOT'),
        ('titanic-air', 'EW ENTER (-1540.', 'TITANIC_AIR_SCREENSHOT'),
        ('malevich', 'EW ENTER (-787.', 'MALEVICH_SCREENSHOT'),
        ('malevich-wide', 'EW ENTER (-480.', 'MALEVICH_WIDE_SCREENSHOT'),
        ('parkcorner', 'EW ENTER (-1509.', 'PARK_CORNER_SCREENSHOT'),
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
        ('fort-parking', 'EW ENTER (-1036.', 'FORT_PARKING_SCREENSHOT'),
        ('fortmetro', 'EW ENTER (-1017.', 'FORT_METRO_SCREENSHOT'),
        ('mall', 'EW FORT ENTER 0 floor 1', 'FORT_INSIDE_SCREENSHOT'),
        ('foodcourt', 'EW FORT ENTER 0 floor 2', 'FOODCOURT_SCREENSHOT'),
        ('gym', 'EW ENTER (-120', 'GYM_SCREENSHOT'),
        ('sann17', 'EW ENTER (-1195.', 'SANNIKOVA_GREEN_SCREENSHOT'),
        ('north-terrace', 'EW ENTER (-908.5', 'NORTH_TERRACE_SCREENSHOT'),
        ('sunset', 'EW ENTER (-929.', 'SUNSET_SCREENSHOT'),
        ('sann17-yard', 'EW ENTER (-127', 'SANNIKOVA_YARD_SCREENSHOT'),
        ('severnygreen', 'EW ENTER (-929.', 'SEVERNY_GREEN_SCREENSHOT'),
        ('severny1', 'EW ENTER (-1105.', 'SEVERNY1_SCREENSHOT'),
        ('severny3', 'EW ENTER (-1021.', 'SEVERNY3_SCREENSHOT'),
        ('severny7', 'EW ENTER (-932.', 'SEVERNY7_SCREENSHOT'),
        ('yakushkina10', 'EW ENTER (-510.', 'YAKUSHKINA10_SCREENSHOT'),
        ('biplane', 'EW PAD 0 ', 'PLANE_SCREENSHOT'),
        ('jet', 'EW PAD 1 ', 'JET_SCREENSHOT'),
        ('helicopter', 'EW PAD 2 ', 'HELICOPTER_SCREENSHOT'),
    ]
    # Each CI runner gets a fresh menu/map test and one disjoint slice.
    # With no environment options the local command still exercises all routes.
    parts = int(os.getenv('EW_PARTS', '1'))
    part = int(os.getenv('EW_PART', '0'))
    if not 0 <= part < parts <= len(routes):
        raise ValueError((part, parts))
    routes = routes[part::parts]
    quick_routes = {'pyaterochka7', 'school962', 'fortmetro', 'mall'}
    exercises = {"kargopolskaya11": fly_from_walk, "jet": test_jet_boost}
    for route,prefix,screenshot_var in routes:
        screenshot = os.getenv(screenshot_var)
        if not args.quick or route in quick_routes or screenshot:
            inspect_route(route,prefix,screenshot,exercises.get(route) if not args.quick else None)
    print(f'EW WEB {"QUICK" if args.quick else "FULL"} OK', flush=True)
    server.shutdown()
