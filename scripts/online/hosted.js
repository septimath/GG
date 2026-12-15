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
  let session = null, events = [], snapshots = new Map();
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
  function disconnect() {
    const old = session;
    session = null;
    if (old) {
      clearTimeout(old.retry);
      clearInterval(old.heartbeat);
      clearTimeout(old.timeout);
      try { old.ws?.close(); } catch { /* browser is leaving */ }
    }
  }
  function stop(phase, message) {
    disconnect();
    events = [];
    snapshots.clear();
    status(phase,message);
  }

  function connect(s) {
    if (session !== s) return;
    const url = new URL(endpoint);
    url.searchParams.set("v",String(V));
    url.searchParams.set("action",s.host ? "create" : "join");
    if (!s.host) url.searchParams.set("code",s.code);
    let ws;
    try { ws = new WebSocket(url); }
    catch { return stop("error","Не удалось открыть сетевое подключение."); }
    s.ws = ws;
    s.connected = false;
    s.timeout = setTimeout(() => ws.close(),7000);
    ws.addEventListener("open",() => {
      if (session !== s || ws !== s.ws) return ws.close();
      send(s,{type:"hello",nick:s.nick});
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
          ID.test(m.id) && ROOM.test(m.code) && m.host === s.host) {
        clearTimeout(s.timeout);
        s.connected=true;
        s.id=m.id;
        s.finish=m.finish===1;
        s.code=m.code;
        s.lastPong=now();
        s.lastPublish=-1e9;
        s.lastRaw="";
        s.lastImpact=-1e9;
        s.isNew=false;
        push(m);
        s.heartbeat=setInterval(()=>{
          if (session!==s||s.ws!==ws) return;
          if (now()-s.lastPong>24000) ws.close();
          else send(s,"ping");
        },8000);
        return;
      }
      if (!s.connected || !m || !ID.test(m.id) || m.id===s.id) return;
      if (m.type==="peer_join" && typeof m.nick==="string" && s.peers.size<5 && !s.peers.has(m.id)) {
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
      if ((s.isNew || !s.host) && s.attempts < 2) {
        for (const id of s.peers) push({type:"peer_leave",id});
        s.peers.clear();
        snapshots.clear();
        s.connected=false;
        s.retry=setTimeout(()=>connect(s),400*(++s.attempts));
      } else stop("error","Связь с сервером потеряна. Откройте лобби заново.");
    });
  }

  function begin(host,nick,code="") {
    nick=typeof nick==="string"?Array.from(nick.normalize("NFC").replace(/[\p{C}\p{Z}\s]+/gu," ").trim()).slice(0,22).join(""):"";
    code=typeof code==="string" ? code.trim() : "";
    if (!nick) return stop("error","Введите никнейм.");
    if (!host && !ROOM.test(code)) return stop("error","Введите четырёхзначный код лобби.");
    stop("connecting");
    session={ws:null,host,nick,code,attempts:0,isNew:true,connected:false,peers:new Set()};
    connect(session);
  }

  window.EarthWalkOnline = Object.freeze({
    create:nick=>begin(true,nick),
    join:(nick,code)=>begin(false,nick,code),
    leave:()=>stop("idle"),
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
  addEventListener("pagehide",disconnect);
})();
