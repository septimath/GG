const V = 1, MAX = 6, PAYLOAD = 2048, LOGIN_MS = 9000, ROOM_MS = 3 * 60 * 60 * 1000;
const OPEN = 1, CODE = /^[1-9][0-9]{3}$/, ID = /^[a-f0-9-]{36}$/;
const HEADERS = { "cache-control": "no-store", "content-type": "application/json; charset=utf-8" };
const json = (value, status = 200) => new Response(JSON.stringify(value), { status, headers: HEADERS });
const frame = (type, fields = {}) => JSON.stringify({ type, ...fields });

function allowed(origin, env) {
  if (origin === "https://septimath.github.io") return true;
  if (env.EW_ALLOW_DEV === "1" && /^http:\/\/(?:127\.0\.0\.1|localhost)(?::[0-9]{1,5})?$/.test(origin || "")) return true;
  return false;
}

function code() {
  let r;
  do { r = crypto.getRandomValues(new Uint16Array(1))[0]; } while (r >= 63000);
  return String(1000 + r % 9000);
}

function reject(message) {
  const [client, server] = Object.values(new WebSocketPair());
  server.accept();
  server.send(frame("status",{phase:"error",message}));
  server.close(4001, "Denied");
  return new Response(null, { status: 101, webSocket: client });
}

async function rateKey(request) {
  const address = request.headers.get("CF-Connecting-IP") || "local";
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(address));
  return Array.from(new Uint8Array(bytes).slice(0,16), x => x.toString(16).padStart(2,"0")).join("");
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method !== "GET") return json({ok:false},405);
    if (url.pathname === "/health") return json({ok:true, service:"EarthWalk relay", protocol:V});
    if (url.pathname !== "/online") return json({ok:false},404);
    if (!allowed(request.headers.get("Origin"),env)) return json({ok:false},403);
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return json({ok:false},426);
    const action = url.searchParams.get("action"), chosen = url.searchParams.get("code") || "";
    if (url.searchParams.get("v") !== String(V)) return reject("Версии игры и сервера различаются. Обновите страницу.");
    if (action !== "create" && !(action === "join" && CODE.test(chosen))) return reject("Введите четырёхзначный код комнаты.");
    try {
      const gate = env.GATE.get(env.GATE.idFromName("entry-v1"));
      const permitted = await gate.fetch("https://gate.internal/join?k=" + await rateKey(request));
      if (!permitted.ok) return reject("Слишком много подключений. Подождите минуту.");
      for (let attempt = 0; attempt < (action === "create" ? 10 : 1); attempt++) {
        const key = action === "create" ? code() : chosen;
        const room = env.ROOMS.get(env.ROOMS.idFromName("room-v1:"+key));
        const res = await room.fetch(new Request(new URL("/"+action+"/"+key,request.url),request));
        if (res.status === 101) return res;
        if (res.status === 404) return reject("Лобби не найдено. Проверьте код у друга.");
        if (res.status === 429) return reject("В лобби уже шесть игроков.");
        if (res.status !== 409) break;
      }
      return reject("Не удалось создать комнату. Попробуйте снова.");
    } catch {
      return reject("Сервер временно недоступен. Попробуйте снова.");
    }
  }
};

export class JoinGate {
  constructor() { this.minute = 0; this.total = 0; this.entries = new Map(); }
  fetch(request) {
    const key = new URL(request.url).searchParams.get("k");
    if (!key || !/^[a-f0-9]{32}$/.test(key)) return json({ok:false},400);
    const minute = Math.floor(Date.now()/60_000);
    if (minute !== this.minute) { this.minute=minute; this.total=0; this.entries.clear(); }
    const n = this.entries.get(key) || 0;
    if (n >= 18 || this.total >= 240) return json({ok:false},429);
    this.entries.set(key,n+1);
    this.total++;
    return json({ok:true});
  }
}

const cleanNick = n => typeof n === "string" ?
  Array.from(n.normalize("NFC").replace(/[\p{C}\p{Z}\s]+/gu," ").trim()).slice(0,22).join("") : "";

function clean(s) {
  if (!s || !["walk","car","air","hidden"].includes(s.mode)) return null;
  const fields = ["x","y","z","yaw","pitch","roll","speed","model"];
  if (fields.some(k => !Number.isFinite(s[k]))) return null;
  if (Math.abs(s.x)>1e6 || Math.abs(s.z)>1e6 || Math.abs(s.y)>3000 ||
      ["yaw","pitch","roll"].some(k=>Math.abs(s[k])>Math.PI+.006) ||
      s.speed<0 || s.speed>340 || !Number.isInteger(s.model) || s.model<0 || s.model>(s.mode==="air"?2:3)) return null;
  const state = {mode:s.mode,teleport:s.teleport===true,airborne:s.airborne===true,boost:s.boost===true,space:[0,1,2].includes(s.space)?s.space:0};
  for (const key of fields) state[key]=s[key];
  // RGB24, signed wheel angle, lamp bits, damage, four dents and four offsets.
  const limits=[0xffffff,127,7,255,0xffffffff,0xffffffff];
  if(s.mode==="car"&&Array.isArray(s.finish)&&s.finish.length===limits.length&&
     s.finish.every((n,i)=>Number.isInteger(n)&&n>=(i===1?-127:0)&&n<=limits[i]))
    state.finish=s.finish.slice();
  return state;
}

export class Room {
  constructor(state) {
    this.ctx = state;
    this.recent = new WeakMap();
    state.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping","pong"));
  }

  connections() {
    return this.ctx.getWebSockets().filter(ws=>ws.readyState===OPEN);
  }

  host(sockets) {
    return sockets.find(ws=>ws.deserializeAttachment()?.host) || null;
  }

  send(ws,type,fields={}) {
    if (ws.readyState !== OPEN) return;
    try { ws.send(frame(type,fields)); } catch { /* already disconnected */ }
  }

  broadcast(sockets,omit,type,fields) {
    for (const ws of sockets) if (ws!==omit && ws.deserializeAttachment()?.nick) this.send(ws,type,fields);
  }

  end(ws, message, status=4001) {
    this.send(ws,"status",{phase:"error",message});
    try { ws.close(status,"EarthWalk"); } catch { /* already disconnected */ }
  }

  sweep(time) {
    const sockets=this.connections(), host=this.host(sockets), info=host?.deserializeAttachment();
    if (info && info.started+ROOM_MS<=time) {
      for (const ws of sockets) this.end(ws,"Время лобби истекло. Создайте новое.",4008);
      return [];
    }
    if (info && !info.nick && info.connected+LOGIN_MS<time) {
      for (const ws of sockets) this.end(ws,"Создатель не открыл лобби.",4008);
      return [];
    }
    for (const ws of sockets) {
      const member=ws.deserializeAttachment();
      if (member && !member.nick && member.connected+LOGIN_MS<time) this.end(ws,"Не получен никнейм.",4008);
    }
    return this.connections();
  }

  fetch(request) {
    const [,action,code]=new URL(request.url).pathname.split("/");
    if (!CODE.test(code||"") || !["create","join"].includes(action) ||
        request.headers.get("Upgrade")?.toLowerCase()!=="websocket") return json({ok:false},400);
    const time=Date.now(), sockets=this.sweep(time), current=this.host(sockets);
    const host=action==="create";
    if (host && sockets.length) return json({ok:false},409);
    if (!host && !current?.deserializeAttachment()?.nick) return json({ok:false},404);
    if (sockets.length>=MAX) return json({ok:false},429);
    const [client,server]=Object.values(new WebSocketPair());
    // No awaits: the room object's admission and socket registration are atomic.
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment({id:crypto.randomUUID(),code,nick:"",host,connected:time,started:current?.deserializeAttachment().started||time});
    return new Response(null,{status:101,webSocket:client});
  }

  webSocketMessage(ws,data) {
    const time=Date.now(), sockets=this.sweep(time), member=ws.deserializeAttachment();
    if (!member || !sockets.includes(ws)) return;
    if (typeof data!=="string" || data.length>PAYLOAD) return this.end(ws,"Пакет слишком большой.",4009);
    const entry=this.recent.get(ws)||{window:time,n:0,stateAt:0,impactAt:0,state:null,actorAt:0,parked:new Map()};
    this.recent.set(ws,entry);
    if (time-entry.window>1000) { entry.window=time; entry.n=0; }
    if (++entry.n>35) return this.end(ws,"Слишком много сообщений.",4009);
    let message;
    try { message=JSON.parse(data); } catch { return this.end(ws,"Повреждённый пакет.",4009); }
    if (!message || typeof message!=="object" || Array.isArray(message)) return;
    if (!member.nick) {
      const nick=message.type==="hello" ? cleanNick(message.nick) : "";
      if (!nick) return this.end(ws,"Введите никнейм.",4009);
      member.nick=nick;
      ws.serializeAttachment(member);
      const {id,code,host}=member;
      this.send(ws,"status",{phase:"connected",id,code,host,finish:1});
      for (const other of sockets) {
        if (other===ws) continue;
        const p=other.deserializeAttachment();
        if (!p?.nick) continue;
        this.send(ws,"peer_join",{id:p.id,nick:p.nick});
        const frames=this.recent.get(other);
        if (frames?.state && time-frames.actorAt<2000) this.send(ws,"snapshot",{id:p.id,state:frames.state});
        for(const item of frames?.parked.values()||[])
          if(time-item.t<2000)this.send(ws,"snapshot",{id:p.id,state:item.state});
      }
      this.broadcast(sockets,ws,"peer_join",{id,nick});
      return;
    }
    if (message.type==="state" && time-entry.stateAt>=65) {
      const state=clean(message.state);
      if (!state) return;
      entry.stateAt=time;
      const vehicle=state.mode==="air"||state.mode==="car";
      if(vehicle&&state.space!==1)entry.parked.delete(state.mode);
      if(vehicle&&state.space===1)entry.parked.set(state.mode,{state,t:time});
      if(!vehicle||state.space===0){
        entry.state=state;
        entry.actorAt=time;
      }
      this.broadcast(sockets,ws,"snapshot",{id:member.id,state});
    } else if (message.type==="impact" && entry.state?.mode==="air" && entry.state.airborne &&
               time-entry.actorAt<800 && time-entry.impactAt>=850 &&
               typeof message.target==="string" && ID.test(message.target) && member.id!==message.target) {
      const other=sockets.find(socket=>socket.deserializeAttachment()?.id===message.target && socket.deserializeAttachment()?.nick);
      if (!other) return;
      entry.impactAt=time;
      this.send(other,"impact",{id:member.id,target:message.target});
    }
  }

  disconnect(ws) {
    const member=ws.deserializeAttachment();
    if (!member || member.closed) return;
    ws.serializeAttachment({...member,closed:true});
    const sockets=this.connections().filter(other=>other!==ws);
    if (member.host) {
      for (const other of sockets) this.end(other,"Создатель закрыл лобби или потерял связь.",4004);
    } else if (member.nick) this.broadcast(sockets,ws,"peer_leave",{id:member.id});
  }

  webSocketClose(ws) {
    this.disconnect(ws);
    try { ws.close(1000); } catch { /* auto-replied by newer runtimes */ }
  }
  webSocketError(ws) {
    this.disconnect(ws);
    try { ws.close(1011); } catch { /* already disconnected */ }
  }
}
