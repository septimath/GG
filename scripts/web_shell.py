"""Use Godot's generated startup code, preserving its feature and progress checks."""
import sys, re, json
from pathlib import Path
site=Path('site')
source=site/(sys.argv[1]+'.html')
revision=sys.argv[1].removeprefix('ew-')
assert re.fullmatch(r'[0-9a-f]{7,40}|local',revision)
s=source.read_text().replace('lang="en"','lang="ru"')
(site/'earthwalk.svg').write_bytes(Path('scripts/icon.svg').read_bytes())
s=s.replace('</head>', f'<meta name="earthwalk-revision" content="{revision}"><link rel="icon" type="image/svg+xml" href="./earthwalk.svg"></head>')
assert 'const GODOT_THREADS_ENABLED = false;' in s
config=json.loads(re.search(r'const GODOT_CONFIG = (.*);',s)[1])
for name,expected in config['fileSizes'].items():
    assert (site/name).stat().st_size==expected and expected>4000000
s=s.replace('</style>','''
#status {visibility:visible;background:radial-gradient(ellipse at 60% 120%,#204856,#0e212a 75%);
 font:16px system-ui,sans-serif;gap:18px;text-align:center}
#status-progress {position:static;width:min(350px,80vw);height:9px;accent-color:#aff0ba}
#status strong {font-size:clamp(34px,7vw,62px);letter-spacing:-2px}
#status small {color:#aff0ba;letter-spacing:.2em}
#status a {color:#aff0ba}
</style>''').replace('<div id="status">','''<div id="status" role="status">
<small>МОСКВА &nbsp; / &nbsp; СВАО</small><strong>EarthWalk</strong>
<div id="phase">Запускаем Godot 4.8…</div>''')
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
