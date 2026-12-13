// The installed app always opens the current deployment. Don't precache any
// Godot packages, HTML revisions, online traffic, or files outside this app.
const scope = new URL(self.registration.scope);
const offlinePage = `<!doctype html>
<html lang="ru"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>OTRADES</title>
<style>
  html{min-height:100%;display:grid;place-items:center;background:#eff1ea;color:#191c20;font:1rem system-ui}
  body{margin:24px;max-width:26rem} h1{font-size:clamp(2rem,10vw,4rem);margin:0}
  p{line-height:1.5} button{font:inherit;color:white;background:#194750;border:0;border-radius:14px;padding:12px 18px;cursor:pointer}
</style>
<h1>OTRADES</h1>
<p>Нет подключения. Чтобы загрузить город, подключитесь к интернету и попробуйте снова.</p>
<form method="get"><button>Повторить</button></form>
</html>`;

self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));
self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.mode !== 'navigate' || request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== scope.origin ||
      (url.pathname !== scope.pathname && url.pathname !== scope.pathname + 'index.html')) return;
  event.respondWith(fetch(request, {cache: 'no-cache'}).catch(() => new Response(offlinePage, {
    headers: {'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store'},
  })));
});
