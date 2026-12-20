"""Use Godot's generated startup code, preserving its feature and progress checks."""
import sys, re, json, gzip, base64, hashlib, os, shutil
from pathlib import Path
from urllib.parse import urlsplit
site=Path('site')
source=site/(sys.argv[1]+'.html')
revision=sys.argv[1].removeprefix('ew-')
assert re.fullmatch(r'[0-9a-f]{7,40}|local',revision)
s=source.read_text().replace('lang="en"','lang="ru"')
# Preserve game gestures on the canvas without blocking zoom or touch elsewhere.
s=s.replace('width=device-width, user-scalable=no, initial-scale=1.0',
            'width=device-width, initial-scale=1.0')
s=s.replace('\ttouch-action: none;\n','',1)
s,title_count=re.subn(r'<title>[^<]*</title>', '<title>OTRADES</title>', s, count=1)
assert title_count==1

online=Path('scripts/online')
peer_js=gzip.decompress(base64.b64decode((online/'peerjs-1.5.5.js.gz.b64').read_bytes()))
assert hashlib.sha256(peer_js).hexdigest()=='7604d8c31bec4f134b0d15c2d80b1d095ea18af005354f439f14291fcd7b4168'
(site/'peerjs-1.5.5.min.js').write_bytes(peer_js)
bridge=(online/'bridge.js').read_bytes()
bridge_file=f"ew-online-{hashlib.sha256(bridge).hexdigest()[:12]}.js"
(site/bridge_file).write_bytes(bridge)
hosted=(online/'hosted.js').read_bytes()
hosted_file=f"ew-hosted-{hashlib.sha256(hosted).hexdigest()[:12]}.js"
(site/hosted_file).write_bytes(hosted)
relay=os.environ.get("EW_HOSTED_RELAY","").strip()
if relay:
    url=urlsplit(relay)
    assert (
        re.fullmatch(r"wss?://[a-zA-Z0-9.-]+(?::[0-9]{1,5})?/online",relay)
        and url.hostname and (url.scheme=="wss" or url.hostname in {"127.0.0.1","localhost"})
    ), "EW_HOSTED_RELAY must be a credential-free wss://…/online URL (loopback ws:// for local tests)"
    s=s.replace('</head>',f'<script>window.EW_HOSTED_RELAY={json.dumps(relay)};</script></head>')

with (site/'credits.txt').open('ab') as credits:
    credits.write(b'\n\nPeerJS 1.5.5 / WebRTC dependencies\n')
    credits.write((online/'PEERJS-LICENSE').read_bytes())
s=s.replace('</head>',f'<script src="./peerjs-1.5.5.min.js"></script><script src="./{bridge_file}"></script><script src="./{hosted_file}"></script></head>')

(site/'earthwalk.svg').write_bytes(Path('scripts/icon.svg').read_bytes())
for name in ('manifest.webmanifest', 'otrades-192.png', 'otrades-512.png',
             'otrades-maskable.png', 'service-worker.js'):
    shutil.copyfile(Path('scripts/pwa')/name, site/name)
s=s.replace('</head>', """<link rel="manifest" href="./manifest.webmanifest">
<meta name="theme-color" content="#eff1ea">
<link rel="apple-touch-icon" href="./otrades-192.png"></head>""")
# Install metadata never touches the renderer or draws over its mobile controls.
s=s.replace('</body>', """<script>
if (window.isSecureContext && 'serviceWorker' in navigator) {
 window.addEventListener('load', () => {
  navigator.serviceWorker.register('./service-worker.js', {scope: './', updateViaCache: 'none'})
   .catch(() => {}); // Installation is optional; browser play still works.
 });
}
</script></body>""")

s=s.replace('</head>', f'<meta name="earthwalk-revision" content="{revision}"><link rel="icon" type="image/svg+xml" href="./earthwalk.svg"></head>')
assert 'const GODOT_THREADS_ENABLED = false;' in s
config=json.loads(re.search(r'const GODOT_CONFIG = (.*);',s)[1])
for name,expected in config['fileSizes'].items():
    assert (site/name).stat().st_size==expected and expected>4000000
# Inline the exact same texture as the menu so even a cold load requires no
# extra request before drawing the skyline. Its size follows session_menu.gd.
skyline_svg=Path('game/ui/landing_skyline.svg').read_bytes()
# Match Godot's stretched TextureRect when a short viewport caps the height.
skyline=base64.b64encode(skyline_svg.replace(b'<svg ', b'<svg preserveAspectRatio="none" ', 1)).decode('ascii')
s=s.replace('</style>','''
#canvas {touch-action:none}
#status {visibility:visible;color:#191c20;isolation:isolate;overflow:hidden;box-sizing:border-box;
 background:#eff1ea url("data:image/svg+xml;base64,SKYLINE_DATA") center bottom /
 100% min(23.0005vw,41vh) no-repeat;
 font:16px system-ui,sans-serif;text-align:center;justify-content:center;align-items:center}
#loading-card {width:min(424px,calc(100vw - 36px));box-sizing:border-box;padding:24px 22px;
 display:flex;flex-direction:column;align-items:center;gap:12px}
#status small {font-size:12px;letter-spacing:.06em;font-weight:700;color:#42484d;
 padding:1px 0}
#status strong {font-size:clamp(36px,8vw,72px);letter-spacing:-.042em;line-height:1.04}
#loading-card #phase {font-size:14px;color:#42484d}
@media (max-height:480px){#loading-card {padding:13px 16px;gap:7px}
 #status strong {font-size:clamp(34px,7vw,54px)}}
#status-progress {position:static;width:min(324px,72vw);height:3px;border:0;border-radius:2px;overflow:hidden;accent-color:#354146}
#status-progress::-webkit-progress-bar {background:#69756c33}
#status-progress::-moz-progress-bar {background:#48504e;border-radius:10px}
#status-progress::-webkit-progress-value {background:#48504e;border-radius:10px}
#status a {color:#333e43}
</style>'''.replace('SKYLINE_DATA',skyline)).replace('<div id="status">','''<div id="status" role="status"><div id="loading-card">
<small>МОСКВА &nbsp; · &nbsp; СВАО</small><strong>OTRADES</strong>
<div id="phase">Запускаем игру…</div>''')
s=s.replace('Your browser does not support JavaScript.', 'Для игры нужен JavaScript.')
s=s.replace('<div id="status-notice"></div>','''<div id="status-notice"></div>
<div id="help" hidden><a href="./">Повторить</a> &nbsp; <a href="classic.html">Классическая версия</a></div></div>
<script>
function reportFailure(){
 const phase = document.getElementById('phase');
 if (!phase) return;
 phase.textContent='Ошибка загрузки. Проверьте подключение и поддержку WebGL 2.';
 const help = document.getElementById('help');
 if (help) help.hidden=false;
}
window.addEventListener("error",()=>{if(document.getElementById("phase"))reportFailure()});
</script>''')
s=s.replace('const GODOT_CONFIG = ',f'window.EW_BUILD_REVISION = {json.dumps(revision)};\nconst GODOT_CONFIG = ',1)
s=s.replace('function displayFailureNotice(err) {','function displayFailureNotice(err) { reportFailure();')
s=s.replace('statusProgress.value = current;',"""// A late engine-progress callback may outlive the loading overlay.
const phase = document.getElementById('phase');
if (!phase) return;
phase.textContent = current>=total ?
'Готовим карту СВАО…' : 'Загружаем город и движок · '+Math.floor(current*100/total)+'%';
statusProgress.value = current;""")
# A real HTML input supports native phone keyboards before Godot takes focus.
identity=Path('scripts/player.html').read_text(encoding='utf8').replace('SKYLINE_DATA',skyline)
assert s.count('engine.startGame({')==1
s=s.replace('<body>', '<body>'+identity, 1)
assert 'id="identity"' in s
s=s.replace('engine.startGame({','window.EWPlayer.start(engine, {',1)
(site/'index.html').write_text(s)
if source.name!='index.html': source.unlink()
assert (site/'classic.html').stat().st_size>100000
assert sum(p.stat().st_size for p in site.rglob('*') if p.is_file())<10**9
