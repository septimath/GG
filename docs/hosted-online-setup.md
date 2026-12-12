# Обычный онлайн EarthWalk из разных сетей

Для участников ничего не устанавливается. Статическая игра остаётся на GitHub Pages. Отдельный WebSocket-сервер пересылает небольшие игровые состояния между браузерами и на время игры держит комнаты в памяти. У участников не нужны аккаунты. У владельца размещения должен быть один аккаунт Cloudflare; отдельный Postgres для этого не нужен. Пользователи LAN по-прежнему открывают адрес своего локального помощника.

## Однократно для владельца

1. Откройте [Workers & Pages в Cloudflare](https://dash.cloudflare.com/?to=/:account/workers-and-pages), выберите создание Worker из GitHub и разрешите доступ только к репозиторию `septimath/GG`.
2. В [настройках Worker Builds](https://developers.cloudflare.com/workers/ci-cd/builds/configuration/) укажите имя `earthwalk-relay`, ветку `main`, корневую папку `services/relay`, команду деплоя `npx wrangler deploy`. Остальное использует конфигурацию в репозитории; отдельные токены для игры не нужны. Если панель просит настроить публичный поддомен `workers.dev`, выберите его в своём аккаунте.
3. После успешного развёртывания уберите `wss://` и `/online` из публичного адреса для браузерной проверки `https://earthwalk-relay.ВАШ-ПОДДОМЕН.workers.dev/health`. Запись в игру имеет вид `wss://earthwalk-relay.ВАШ-ПОДДОМЕН.workers.dev/online`. Это публичный URL, **не ключ**; его можно сообщить помощнику для последнего шага.
4. Для GitHub Pages укажите этот адрес в переменной репозитория Actions `EW_HOSTED_RELAY` или одной строкой в `scripts/online/hosted-url.txt`, затем заново опубликуйте игру. До включения адреса старая сетевая схема остаётся по умолчанию. Ни пароль, ни API-токен Cloudflare в исходники не помещаются.

[Cloudflare WebSockets / Durable Objects](https://developers.cloudflare.com/durable-objects/best-practices/websockets/) · [Лимиты](https://developers.cloudflare.com/durable-objects/platform/limits/).
