const V = 1, MAX = 6, PAYLOAD = 2048, LOGIN_MS = 9000, ROOM_MS = 3 * 60 * 60 * 1000;
const PUBLIC_MAX = 10, RESUME_MS = 15_000;
const SERVERS = Object.freeze([1,2,3].map(n => Object.freeze({id:`otradnoye-${n}`,name:`Отрадное №${n}`})));
const PUBLIC_ID = new Set(SERVERS.map(server => server.id));
const WORLD_DEFAULT = Object.freeze({weather:1,hour:16,light:0,season:1,snow:0,traffic:2,people:2,cars:true,aircraft:true});
const WORLD_BOUNDS = Object.freeze({weather:5,hour:23,light:1,season:4,snow:3,traffic:4,people:7});
const OPEN = 1, CODE = /^[1-9][0-9]{3}$/, ID = /^[a-f0-9-]{36}$/;
const HEADERS = { "cache-control": "no-store", "content-type": "application/json; charset=utf-8" };
const json = (value, status = 200, origin = "") => new Response(JSON.stringify(value), {
  status, headers: origin ? {...HEADERS,"access-control-allow-origin":origin,vary:"Origin"} : HEADERS
});
const publicRoom = (env,id) => env.ROOMS.get(env.ROOMS.idFromName("public-v1:"+id));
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
    const origin = request.headers.get("Origin");
    if (url.pathname === "/servers" || url.pathname.startsWith("/servers/")) {
      if (!allowed(origin,env)) return json({ok:false},403);
      if (url.pathname === "/servers") {
        const servers = await Promise.all(SERVERS.map(async server => {
          try {
            const res = await publicRoom(env,server.id).fetch("https://room.internal/directory/"+server.id);
            if (!res.ok) throw Error("directory");
            return {...server,capacity:PUBLIC_MAX,available:true,...await res.json()};
          } catch {
            return {...server,capacity:PUBLIC_MAX,available:false,status:"offline",count:null,players:[]};
          }
        }));
        return json({ok:true,servers},200,origin);
      }
      const [, , id, action, rest] = url.pathname.split("/");
      if (action !== "ping" || rest !== undefined || !PUBLIC_ID.has(id)) return json({ok:false},404,origin);
      try {
        const res = await publicRoom(env,id).fetch("https://room.internal/probe/"+id);
        return json({ok:res.ok},res.ok ? 200 : 503,origin);
      } catch { return json({ok:false},503,origin); }
    }
    if (url.pathname !== "/online") return json({ok:false},404);
    if (!allowed(request.headers.get("Origin"),env)) return json({ok:false},403);
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return json({ok:false},426);
    const action = url.searchParams.get("action"), chosen = url.searchParams.get("code") || "";
    if (url.searchParams.get("v") !== String(V)) return reject("Версии игры и сервера различаются. Обновите страницу.");
    const serverId = url.searchParams.get("server") || "", resumeId = url.searchParams.get("resume") || "";
    if (action === "public") {
      if (!PUBLIC_ID.has(serverId)) return reject("Сервер не найден.");
      if (resumeId && !ID.test(resumeId)) return reject("Не удалось восстановить подключение.");
    } else if (action !== "create" && !(action === "join" && CODE.test(chosen))) return reject("Введите четырёхзначный код комнаты.");
    try {
      const gate = env.GATE.get(env.GATE.idFromName("entry-v1"));
      const permitted = await gate.fetch("https://gate.internal/join?k=" + await rateKey(request));
      if (!permitted.ok) return reject("Слишком много подключений. Подождите минуту.");
      if (action === "public") {
        const target = new URL("/public/"+serverId,request.url);
        if (resumeId) target.searchParams.set("resume",resumeId);
        const res = await publicRoom(env,serverId).fetch(new Request(target,request));
        if (res.status === 101) return res;
        if (res.status === 429) return reject("Сервер заполнен (10/10).");
        if (res.status === 409) return reject("Подключение уже восстанавливается.");
        if (res.status === 410) return reject("Срок восстановления подключения истёк. Войдите снова.");
        return reject("Не удалось войти на сервер. Попробуйте снова.");
      }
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
    this.publicState = null;
    // Constructor gate restores shared state before any wake/event; legacy rooms never write it.
    state.blockConcurrencyWhile(async () => {
      this.publicState = await state.storage.get("public") || this.newPublic(Date.now());
    });
    state.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping","pong"));
  }

  connections() {
    return this.ctx.getWebSockets().filter(ws=>ws.readyState===OPEN && !ws.deserializeAttachment()?.closed);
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

  newPublic(now,revision=0) {
    return {revision,clockAt:now,settings:{...WORLD_DEFAULT},admin:null,lastJoined:now-1,engaged:false,held:{}};
  }

  persistPublic() {
    this.ctx.waitUntil(this.ctx.storage.put("public", this.publicState));
  }

  publicSockets(omit=null) {
    return this.connections().filter(ws=>ws!==omit && ws.deserializeAttachment()?.public);
  }

  publicPlayers(sockets,includeReserved=false) {
    const active = sockets.map(ws=>ws.deserializeAttachment()).filter(p=>p?.nick);
    const reserved = includeReserved ? Object.values(this.publicState.held).filter(p=>!active.some(q=>q.id===p.id)) : [];
    return [...active,...reserved].sort((a,b)=>a.connected-b.connected || a.id.localeCompare(b.id));
  }

  publicWorld(time) {
    const {revision,clockAt,settings}=this.publicState;
    return {revision,clockAt,settings,serverTime:time};
  }

  publicRoster(sockets) {
    const players=this.publicPlayers(sockets).map(({id,nick})=>({id,nick,admin:id===this.publicState.admin}));
    this.broadcast(sockets,null,"roster",{players});
  }

  // Synchronous and atomic with pending-socket registration: no await in admission or login.
  upkeepPublic(time, omit=null) {
    const sockets = this.publicSockets(omit);
    let changed = false, next = Infinity;
    for (const ws of sockets) {
      const player = ws.deserializeAttachment();
      if (!player.nick && player.connected+LOGIN_MS<=time) {
        ws.serializeAttachment({...player,closed:true});
        this.end(ws,"Не получен никнейм.",4008);
      } else if (!player.nick) next=Math.min(next,player.connected+LOGIN_MS);
    }
    const live = this.publicSockets(omit);
    for (const [id,held] of Object.entries(this.publicState.held)) {
      if (held.expires<=time) { delete this.publicState.held[id]; changed=true; }
      else next=Math.min(next,held.expires);
    }
    const active = this.publicPlayers(live);
    if (!active.length && !Object.keys(this.publicState.held).length && this.publicState.engaged) {
      this.publicState=this.newPublic(time,this.publicState.revision+1);
      changed=true;
    }
    if (!active.some(p=>p.id===this.publicState.admin) && !this.publicState.held[this.publicState.admin]) {
      const admin=active[0]?.id || null;
      if (this.publicState.admin!==admin) { this.publicState.admin=admin; changed=true; }
    }
    if (changed) {
      this.persistPublic();
      this.publicRoster(live);
    }
    // Only schedule alarms when deadlines change; movement/heartbeat does not write storage.
    if (next!==this.nextPublicAlarm) {
      this.nextPublicAlarm=next;
      if (Number.isFinite(next)) this.ctx.waitUntil(this.ctx.storage.setAlarm(next));
      else if (this.hadPublicAlarm) this.ctx.waitUntil(this.ctx.storage.deleteAlarm());
      this.hadPublicAlarm=Number.isFinite(next);
    }
    return live;
  }

  alarm() {
    this.nextPublicAlarm=undefined;
    this.hadPublicAlarm=false;
    this.upkeepPublic(Date.now());
  }

  fetchPublic(request,action,room) {
    const time=Date.now(), sockets=this.upkeepPublic(time);
    if (action==="probe") return json({ok:true});
    if (action==="directory") {
      const players=this.publicPlayers(sockets,true).map(({id,nick,expires})=>({
        nick,admin:id===this.publicState.admin,reconnecting:Number.isFinite(expires)
      }));
      return json({count:players.length,players});
    }
    if (request.headers.get("Upgrade")?.toLowerCase()!=="websocket") return json({ok:false},400);
    const resumeId=new URL(request.url).searchParams.get("resume") || "";
    const existing=resumeId && this.publicPlayers(sockets,true).find(p=>p.id===resumeId);
    if (resumeId && !existing) return json({ok:false},410);
    const pending=sockets.map(ws=>ws.deserializeAttachment()).filter(p=>!p.nick);
    if (existing && pending.some(p=>p.resumeId===resumeId)) return json({ok:false},409);
    if (!existing && this.publicPlayers(sockets,true).length+pending.filter(p=>!p.resumeId).length>=PUBLIC_MAX)
      return json({ok:false},429);
    const [client,server]=Object.values(new WebSocketPair());
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment({public:true,code:room,nick:"",connected:time,resumeId:existing ? resumeId : ""});
    this.upkeepPublic(time);
    return new Response(null,{status:101,webSocket:client});
  }

  loginPublic(ws,member,nick,message,time,sockets) {
    const state=this.publicState;
    const oldSocket=member.resumeId ? sockets.find(s=>s.deserializeAttachment()?.id===member.resumeId) : null;
    const old=oldSocket?.deserializeAttachment() || state.held[member.resumeId];
    if (member.resumeId && (!old || typeof message.resume!=="string" || old.resume!==message.resume))
      return this.end(ws,"Срок восстановления подключения истёк. Войдите снова.",4008);
    const id=old?.id || crypto.randomUUID(), resume=crypto.randomUUID();
    const joined=old?.connected ?? Math.max(time,(state.lastJoined ?? 0)+1);
    if (!old) state.lastJoined=joined;
    const user={id,resume,nick:old?.nick || nick,connected:joined,public:true,code:member.code};
    ws.serializeAttachment(user);
    if (oldSocket) {
      oldSocket.serializeAttachment({...old,closed:true});
      try { oldSocket.close(4000,"Reconnected"); } catch { /* closing */ }
    }
    delete state.held[id];
    state.engaged=true;
    if (!state.admin) state.admin=id;
    this.persistPublic();
    const live=this.upkeepPublic(time);
    const admin=id===state.admin;
    this.send(ws,"status",{phase:"connected",id,code:member.code,host:admin,finish:1,public:true,admin,resume});
    for (const other of live) {
      if (other===ws) continue;
      const otherUser=other.deserializeAttachment();
      if (!otherUser?.nick) continue;
      this.send(ws,"peer_join",{id:otherUser.id,nick:otherUser.nick,admin:otherUser.id===state.admin});
      this.sendFresh(ws,other,otherUser.id,time);
    }
    if (!oldSocket) this.broadcast(live,ws,"peer_join",{id,nick:user.nick,admin});
    this.publicRoster(live);
    this.send(ws,"world",this.publicWorld(time));
  }

  sendFresh(ws,other,id,time) {
    const frames=this.recent.get(other);
    if (frames?.state && time-frames.actorAt<2000) this.send(ws,"snapshot",{id,state:frames.state});
    for (const item of frames?.parked.values()||[])
      if (time-item.t<2000) this.send(ws,"snapshot",{id,state:item.state});
  }

  setPublicWorld(ws,member,settings,time,sockets) {
    const state=this.publicState;
    if (member.id!==state.admin) return this.send(ws,"world_error",{message:"Настройки мира меняет администратор."});
    if (time-(this.recent.get(ws).worldAt||0)<200) return;
    this.recent.get(ws).worldAt=time;
    if (!settings || typeof settings!=="object" || Array.isArray(settings))
      return this.send(ws,"world_error",{message:"Не удалось применить настройки мира."});
    for (const [key,value] of Object.entries(settings)) {
      const good=Object.hasOwn(WORLD_BOUNDS,key) ? Number.isInteger(value) && value>=0 && value<=WORLD_BOUNDS[key] :
        (key==="cars" || key==="aircraft") && typeof value==="boolean";
      if (!good) return this.send(ws,"world_error",{message:"Недопустимая настройка мира."});
    }
    const next={...state.settings,...settings};
    const newHour=Object.hasOwn(settings,"hour");
    const changeClock=newHour || next.light!==state.settings.light;
    if (!changeClock && Object.keys(settings).every(key=>next[key]===state.settings[key])) return;
    if (changeClock) {
      if (!newHour && state.settings.light===1) next.hour=(next.hour+Math.max(0,time-state.clockAt)/30_000)%24;
      state.clockAt=time;
    }
    state.settings=next;
    state.revision++;
    this.persistPublic();
    this.broadcast(sockets,null,"world",this.publicWorld(time));
  }

  disconnectPublic(ws,member,immediate=false) {
    ws.serializeAttachment({...member,closed:true});
    const time=Date.now();
    if (member.nick) {
      if (!immediate) this.publicState.held[member.id]={
        id:member.id,nick:member.nick,resume:member.resume,connected:member.connected,expires:time+RESUME_MS
      };
      this.persistPublic();
    }
    const live=this.upkeepPublic(time,ws);
    if (member.nick) this.broadcast(live,ws,"peer_leave",{id:member.id});
    this.publicRoster(live);
  }

  fetch(request) {
    const [,action,code]=new URL(request.url).pathname.split("/");
    if (PUBLIC_ID.has(code) && ["public","directory","probe"].includes(action)) return this.fetchPublic(request,action,code);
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
    const time=Date.now(), member=ws.deserializeAttachment();
    const sockets=member?.public ? this.upkeepPublic(time) : this.sweep(time);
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
      if (member.public) return this.loginPublic(ws,member,nick,message,time,sockets);
      member.nick=nick;
      ws.serializeAttachment(member);
      const {id,code,host}=member;
      this.send(ws,"status",{phase:"connected",id,code,host,finish:1});
      for (const other of sockets) {
        if (other===ws) continue;
        const p=other.deserializeAttachment();
        if (!p?.nick) continue;
        this.send(ws,"peer_join",{id:p.id,nick:p.nick});
        this.sendFresh(ws,other,p.id,time);
      }
      this.broadcast(sockets,ws,"peer_join",{id,nick});
      return;
    }
    if (member.public && message.type==="world_set")
      return this.setPublicWorld(ws,member,message.settings,time,sockets);
    if (member.public && message.type==="leave") {
      this.disconnectPublic(ws,member,true);
      try { ws.close(1000,"Left"); } catch { /* already disconnected */ }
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
    if (member.public) return this.disconnectPublic(ws,member);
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
