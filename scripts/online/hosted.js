/* Hosted room client. Activated only by a configured deployment endpoint. */
(() => {
  "use strict";
  if (window.EW_LOCAL_LAN || !window.EW_HOSTED_RELAY) return;
  let endpoint;
  try {
    endpoint = new URL(window.EW_HOSTED_RELAY);
    const development = ["127.0.0.1","localhost"].includes(endpoint.hostname) &&
      ["127.0.0.1","localhost"].includes(location.hostname) &&
      location.protocol === "http:" && endpoint.protocol === "ws:";
    if ((endpoint.protocol !== "wss:" && !development) || endpoint.pathname !== "/online" ||
        endpoint.username || endpoint.password || endpoint.search || endpoint.hash) return;
  } catch { return; }

  const V = 1, ID = /^[a-f0-9-]{36}$/, ROOM = /^[1-9][0-9]{3}$/;
  const PUBLIC = new Map([1,2,3].map(n=>[`otradnoye-${n}`,`Отрадное №${n}`]));
  const emptyDirectory = status => [...PUBLIC].map(([id,name])=>({id,name,status,count:null,capacity:10,players:[],ping:null}));
  let session = null, events = [], snapshots = new Map();
  let directoryController=null, directoryTimer=null, directoryRows=emptyDirectory("loading");
  async function refreshDirectory(controller) {
    const timeout = new AbortController();
    const cancelled = () => timeout.abort();
    controller.signal.addEventListener("abort",cancelled,{once:true});
    const limit=setTimeout(cancelled,4800);
    async function request(path) {
      const t=performance.now();
      const url=new URL(path,endpoint);
      url.protocol=endpoint.protocol==="wss:" ? "https:" : "http:";
      const response=await fetch(url,{signal:timeout.signal,cache:"no-store",credentials:"omit"});
      if(!response.ok) throw Error("Directory unavailable");
      const body=await response.json();
      if(body?.ok!==true) throw Error("Directory unavailable");
      return {body,ping:Math.max(1,Math.round(performance.now()-t))};
    }
    try {
      const [{body},...pings]=await Promise.all([
        request("/servers"), ...[...PUBLIC.keys()].map(id=>request(`/servers/${id}/ping`).catch(()=>null))
      ]);
      if(directoryController!==controller || controller.signal.aborted) return;
      if(!Array.isArray(body.servers)) throw Error("Invalid directory");
      directoryRows=[...PUBLIC].map(([id,name],index)=>{
        const row=body.servers.find(s=>s?.id===id);
        if(!row || row.status==="offline" || !Number.isInteger(row.count) || row.count<0 || row.count>10 || !Array.isArray(row.players))
          return {id,name,status:"offline",count:null,capacity:10,players:[],ping:null};
        const players=row.players.slice(0,10).filter(p=>typeof p?.nick==="string")
          .map(p=>({nick:Array.from(p.nick).slice(0,22).join(""),admin:p.admin===true}));
        return {id,name,status:"online",count:row.count,capacity:10,players,ping:pings[index]?.ping??null};
      });
    } catch {
      if(directoryController===controller && !controller.signal.aborted) directoryRows=emptyDirectory("offline");
    } finally {
      clearTimeout(limit);
      controller.signal.removeEventListener("abort",cancelled);
      if(directoryController===controller && !controller.signal.aborted)
        directoryTimer=setTimeout(()=>refreshDirectory(controller),5200);
    }
  }
  function watchDirectory(active) {
    if(active && directoryController) return;
    clearTimeout(directoryTimer);
    directoryController?.abort();
    directoryController=null;
    if(active) {
      directoryRows=emptyDirectory("loading");
      directoryController=new AbortController();
      refreshDirectory(directoryController);
    }
  }
  const now = () => performance.now();
  // Keep wreck, empty vehicle and actor separate across a slow render frame.
  // Refresh insertion order so a newer boarding sample always wins.
  function queue(id,state) {
    const vehicle=state?.mode==="air"||state?.mode==="car";
    if(vehicle&&state.space!==1)snapshots.delete(id+"/"+state.mode+"/1");
    const key=vehicle&&(state.space===1||state.space===2)?id+"/"+state.mode+"/"+state.space:id;
    snapshots.delete(key);
    snapshots.set(key,{type:"snapshot",id,state});
  }
  function forget(id) {
    for(const key of snapshots.keys())if(key===id||key.startsWith(id+"/"))snapshots.delete(key);
  }
  const push = event => { if (events.length >= 96) events.shift(); events.push(event); };
  const status = (phase, message) => push({type:"status",phase,message});
  function send(s, value) {
    if (s.ws?.readyState === WebSocket.OPEN && s.ws.bufferedAmount < 12000)
      s.ws.send(typeof value === "string" ? value : JSON.stringify(value));
  }
  function disconnect(explicit=false) {
    const old = session;
    session = null;
    if (old) {
      clearTimeout(old.retry);
      clearInterval(old.heartbeat);
      clearTimeout(old.timeout);
      clearTimeout(old.worldTimer);
      if (explicit && old.public && old.connected) send(old,{type:"leave"});
      try { old.ws?.close(); } catch { /* browser is leaving */ }
    }
  }
  function stop(phase, message, explicit=false) {
    disconnect(explicit);
    events = [];
    snapshots.clear();
    status(phase,message);
  }

  function connect(s) {
    if (session !== s) return;
    const url = new URL(endpoint);
    url.searchParams.set("v",String(V));
    url.searchParams.set("action",s.public ? "public" : s.host ? "create" : "join");
    if(s.public) {
      url.searchParams.set("server",s.code);
      if(s.resume && ID.test(s.id)) url.searchParams.set("resume",s.id);
    } else if (!s.host) url.searchParams.set("code",s.code);
    let ws;
    try { ws = new WebSocket(url); }
    catch { return stop("error","Не удалось открыть сетевое подключение."); }
    s.ws = ws;
    s.connected = false;
    s.timeout = setTimeout(() => ws.close(),7000);
    ws.addEventListener("open",() => {
      if (session !== s || ws !== s.ws) return ws.close();
      send(s,{type:"hello",nick:s.nick,...(s.public && s.resume ? {resume:s.resume} : {})});
    });
    ws.addEventListener("message", event => {
      if (session !== s || ws !== s.ws || typeof event.data !== "string") return;
      if (event.data === "pong") { s.lastPong=now(); return; }
      if (event.data.length > 4096) return ws.close(4009);
      let m;
      try { m=JSON.parse(event.data); } catch { return; }
      if (m?.type === "status" && m.phase === "error") {
        return stop("error",typeof m.message === "string" ? m.message : "Подключение прервано.");
      }
      if (!s.connected && m?.type === "status" && m.phase === "connected" &&
          ID.test(m.id) && (s.public ? m.public===true : ROOM.test(m.code) && m.host===s.host)) {
        clearTimeout(s.timeout);
        s.connected=true;
        s.id=m.id;
        s.finish=m.finish===1;
        if(!s.public) s.code=m.code;
        else {
          s.resume=typeof m.resume==="string" && m.resume.length<150 ? m.resume : "";
          s.attempts=0;
        }
        s.lastPong=now();
        s.lastPublish=-1e9;
        s.lastRaw="";
        s.lastImpact=-1e9;
        s.isNew=false;
        const {resume:_,...visible}=m;
        push(s.public ? {...visible,code:s.code} : visible);
        s.heartbeat=setInterval(()=>{
          if (session!==s||s.ws!==ws) return;
          if (now()-s.lastPong>24000) ws.close();
          else send(s,"ping");
        },8000);
        return;
      }
      if (!s.connected || !m) return;
      if(s.public && (m.type==="roster" || m.type==="world" || m.type==="world_error")) { push(m); return; }
      if (!ID.test(m.id) || m.id===s.id) return;
      if (m.type==="peer_join" && typeof m.nick==="string" && s.peers.size<(s.public ? 9 : 5) && !s.peers.has(m.id)) {
        s.peers.add(m.id);s.lastRaw="";push(m);
      } else if (m.type==="peer_leave" && s.peers.delete(m.id)) {
        forget(m.id);push(m);
      } else if (m.type==="snapshot" && s.peers.has(m.id)) {
        queue(m.id,m.state);
      } else if (m.type==="impact" && m.target===s.id && s.peers.has(m.id)) {
        push(m);
      }
    });
    ws.addEventListener("close", () => {
      if (session !== s || ws !== s.ws) return;
      clearTimeout(s.timeout);
      clearInterval(s.heartbeat);
      clearTimeout(s.worldTimer);
      s.worldTimer=null;
      s.pendingWorld=null;
      if ((s.isNew || !s.host) && s.attempts < 2) {
        for (const id of s.peers) push({type:"peer_leave",id});
        s.peers.clear();
        snapshots.clear();
        s.connected=false;
        s.retry=setTimeout(()=>connect(s),400*(++s.attempts));
      } else stop("error","Связь с сервером потеряна. Откройте лобби заново.");
    });
  }

  function begin(host,nick,code="",isPublic=false) {
    nick=typeof nick==="string"?Array.from(nick.normalize("NFC").replace(/[\p{C}\p{Z}\s]+/gu," ").trim()).slice(0,22).join(""):"";
    code=typeof code==="string" ? code.trim() : "";
    if (!nick) return stop("error","Введите никнейм.");
    if(isPublic && !PUBLIC.has(code)) return stop("error","Сервер не найден.");
    if (!host && !isPublic && !ROOM.test(code)) return stop("error","Введите четырёхзначный код лобби.");
    stop("connecting",undefined,true);
    session={ws:null,host,nick,code,public:isPublic,attempts:0,isNew:true,connected:false,peers:new Set()};
    connect(session);
  }

  window.EarthWalkOnline = Object.freeze({
    create:nick=>begin(true,nick),
    join:(nick,code)=>begin(false,nick,code),
    joinPublic:(nick,id)=>begin(false,nick,id,true),
    watchDirectory,
    directory:()=>JSON.stringify(directoryRows),
    worldSet(raw) {
      const s=session;
      if(!s?.connected || !s.public || typeof raw!=="string" || raw.length>320) return;
      let settings;
      try { settings=JSON.parse(raw); } catch { return; }
      if(!settings || typeof settings!=="object" || Array.isArray(settings)) return;
      s.pendingWorld={...s.pendingWorld,...settings};
      if(s.worldTimer!=null) return;
      // Keep rapid keyboard or touch edits under the room's update rate;
      // server-acknowledged settings still drive the UI and simulation.
      const delay=Math.max(25,235-(now()-(s.lastWorldSent??-1e9)));
      s.worldTimer=setTimeout(()=>{
        s.worldTimer=null;
        if(session!==s || !s.connected || !s.pendingWorld) return;
        const change=s.pendingWorld;
        s.pendingWorld=null;
        s.lastWorldSent=now();
        send(s,{type:"world_set",settings:change});
      },delay);
    },
    leave:()=>stop("idle",undefined,true),
    publish(raw) {
      const s=session,time=now();
      if (!s?.connected || typeof raw!=="string" || raw.length>1600) return;
      let state;
      try { state=JSON.parse(raw); } catch { return; }
      if (!state || time-s.lastPublish < (raw===s.lastRaw ? 1400 : state.teleport===true ? 66 : 95)) return;
      s.lastPublish=time;
      s.lastRaw=raw;
      // Existing v1 relays advertise no extensions. Continue using their
      // original allowlist until the Worker explicitly opts in.
      if(!s.finish)delete state.finish;
      send(s,{type:"state",state});
    },
    impact(target) {
      const s=session,time=now();
      if (!s?.connected || !s.peers.has(target) || time-s.lastImpact<850) return;
      s.lastImpact=time;send(s,{type:"impact",target});
    },
    drain() {
      const values=JSON.stringify([...events,...snapshots.values()]);
      events=[];snapshots.clear();
      return values;
    }
  });
  addEventListener("pagehide",()=>{ watchDirectory(false); disconnect(true); });
})();
