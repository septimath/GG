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
s=s.replace('</style>','''
#canvas {touch-action:none}
#status {visibility:visible;color:#191c20;isolation:isolate;overflow:hidden;
 background:radial-gradient(ellipse at 6% 18%,#beeffc,transparent 52%),
 radial-gradient(ellipse at 92% 74%,#c7fac4,transparent 56%),
 radial-gradient(ellipse at 15% 106%,#a5dbfb,transparent 60%),linear-gradient(130deg,#e3f6ff,#fcfffe 52%,#ecffeb);
 font:16px system-ui,sans-serif;gap:16px;text-align:center}
#status::before {content:"";position:absolute;z-index:-2;inset:-85% -15% 48%;border-radius:50%;
 border:2px solid #fffc;box-shadow:0 15px 55px #48566022,inset 0 -10px 55px #fff9;transform:rotate(16deg)}
#status::after {content:"";position:absolute;z-index:-1;box-sizing:border-box;width:min(450px,92vw);height:min(270px,88vh);
 background:linear-gradient(145deg,#fff9,#fff3);border:1px solid #fffe;border-radius:30px;
 box-shadow:0 14px 34px #14141412,inset 0 1px 0 #fffb}
#status-progress {position:static;width:min(324px,72vw);height:7px;border:0;border-radius:10px;overflow:hidden;accent-color:#354146}
#status-progress::-webkit-progress-bar {background:#ffffffb8}
#status-progress::-moz-progress-bar {background:#48504e;border-radius:10px}
#status-progress::-webkit-progress-value {background:#48504e;border-radius:10px}
#status strong {font-size:clamp(37px,7vw,60px);letter-spacing:-.055em;line-height:1.05}
#status small {font-size:12px;letter-spacing:.12em;font-weight:650;color:#42484d}
#status a {color:#333e43}
#phase {font-size:14px;color:#42484d}
</style>''').replace('<div id="status">','''<div id="status" role="status">
<small>МОСКВА &nbsp; / &nbsp; СВАО</small><strong>OTRADES</strong>
<div id="phase">Запускаем игру…</div>''')
s=s.replace('Your browser does not support JavaScript.', 'Для игры нужен JavaScript.')
s=s.replace('<div id="status-notice"></div>','''<div id="status-notice"></div>
<div id="help" hidden><a href="./">Повторить</a> &nbsp; <a href="classic.html">Классическая версия</a></div>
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
(site/'index.html').write_text(s)
if source.name!='index.html': source.unlink()
assert (site/'classic.html').stat().st_size>100000
assert sum(p.stat().st_size for p in site.rglob('*') if p.is_file())<10**9
