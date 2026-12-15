/* EarthWalk ephemeral WebRTC rooms. PeerJS transports signaling, not game state. */
(() => {
  "use strict";
  const V=1, PREFIX="earthwalk-svao-v1-room-", MAX=6, TTL=20_000, LINK_TTL=60_000;
  let session=null, events=[], snapshots=new Map();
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
  const push=e=>{if(events.length>=128)events.shift(); events.push(e);};
  const status=(phase,info={})=>push({type:"status",phase,...info});
  const now=()=>performance.now();
  const validId=id=>typeof id==="string"&&/^[a-z0-9][a-z0-9_-]{0,95}$/i.test(id);
  const nickOf=n=>typeof n==="string"?Array.from(n.normalize("NFC").replace(/[\p{C}\p{Z}\s]+/gu," ").trim()).slice(0,22).join(""):"";
  function clean(s) {
    if(!s||!["walk","car","air","hidden"].includes(s.mode))return null;
    const fields=["x","y","z","yaw","pitch","roll","speed","model"];
    if(fields.some(k=>!Number.isFinite(s[k])))return null;
    if(Math.abs(s.x)>1000000||Math.abs(s.z)>1000000||Math.abs(s.y)>8000||
      ["yaw","pitch","roll"].some(k=>Math.abs(s[k])>Math.PI+.001)||
      Math.abs(s.speed)>320||!Number.isInteger(s.model)||s.model<0||s.model>3)return null;
    const state={mode:s.mode,teleport:s.teleport===true,airborne:s.airborne===true,
                 boost:s.boost===true,space:[0,1,2].includes(s.space)?s.space:0};
    for(const k of fields)state[k]=s[k];
    // RGB24, signed wheel angle, lamp bits, damage, four dents and four offsets.
    const limits=[0xffffff,127,7,255,0xffffffff,0xffffffff];
    if(s.mode==="car"&&Array.isArray(s.finish)&&s.finish.length===limits.length&&
       s.finish.every((n,i)=>Number.isInteger(n)&&n>=(i===1?-127:0)&&n<=limits[i]))
      state.finish=s.finish.slice();
    return state;
  }
  function randomCode() {
    let r;
    do{r=crypto.getRandomValues(new Uint16Array(1))[0];}while(r>=60000);
    return String(r%10000).padStart(4,"0");
  }
  function send(link,t,data={}) {
    if(!link?.conn.open||(link.conn.dataChannel?.bufferedAmount||0)>12_000)return;
    try{link.conn.send(JSON.stringify({v:V,t,...data}));}catch(_){link.conn.close();}
  }
  function broadcast(s,t,data,omit="") {
    for(const [id,link] of s.links)if(id!==omit&&s.names.has(id))send(link,t,data);
  }
  function reset(phase,message="") {
    const old=session;
    session=null; events=[]; snapshots.clear();
    if(old){
      if(old.host)for(const link of old.links.values())send(link,"closed");
      clearInterval(old.timer); old.peer?.destroy();
    }
    status(phase,message?{message}:{});
  }
  const fail=message=>reset("error",message);
  function ready(s) {
    s.phase="connected";
    status("connected",{code:s.code,id:s.id,host:s.host});
  }
  function cache(s,id,state) {
    let frames=s.states.get(id);
    if(!frames){frames=new Map();s.states.set(id,frames);}
    if(state.mode==="air"||state.mode==="car"){
      if(state.space!==1)frames.delete(state.mode);
      if(state.space===2)return;
      if(state.space===1){frames.set(state.mode,{state,t:now()});return;}
    }
    frames.set("actor",{state,t:now()});
  }
  function remove(s,id) {
    if(!s.names.delete(id))return;
    forget(id); s.states.delete(id);
    push({type:"peer_leave",id});
  }
  function remember(s,id,raw) {
    const nick=nickOf(raw);
    if(!nick||!validId(id)||id===s.id||s.names.size>=MAX-1||s.names.has(id))return false;
    s.names.set(id,nick); push({type:"peer_join",id,nick}); return true;
  }
  function closeLink(s,id,link) {
    if(session!==s||s.links.get(id)!==link)return;
    s.links.delete(id);
    if(!s.host)return fail("Лобби закрылось или связь с создателем потеряна.");
    if(s.names.has(id)){remove(s,id);broadcast(s,"gone",{id});}
  }
  function impact(s,id,target) {
    if(!validId(target)||id===target||(target!==s.id&&!s.names.has(target)))return;
    if(target===s.id)push({type:"impact",id,target});
    else send(s.links.get(target),"impact",{id,target});
  }
  function receive(s,id,link,wire) {
    if(session!==s||s.links.get(id)!==link)return;
    if(typeof wire!=="string"||wire.length>4096)return link.conn.close();
    const time=now();
    if(time-link.rate>1000){link.rate=time;link.count=0;}
    if(++link.count>150)return link.conn.close();
    let m;
    try{m=JSON.parse(wire);}catch(_){return link.conn.close();}
    if(!m||m.v!==V)return link.conn.close();
    if(m.t==="ping"){if(!s.host||s.names.has(id))link.last=time;return;}
    if(s.host){
      if(!s.names.has(id)){
        if(m.t!=="hello"||!remember(s,id,m.nick))return link.conn.close();
        link.last=time;
        const roster=[{id:s.id,nick:s.nick}];
        for(const [pid,nick] of s.names)if(pid!==id)roster.push({id:pid,nick});
        send(link,"welcome",{id,roster});
        for(const p of roster)for(const frame of s.states.get(p.id)?.values()||[])
          if(time-frame.t<2000)send(link,"state",{id:p.id,state:frame.state});
        broadcast(s,"present",{id,nick:s.names.get(id)},id);
        return;
      }
      link.last=time;
      if(m.t==="state"&&time-link.lastState>=45){
        const state=clean(m.state);
        if(!state)return;
        link.lastState=time;
        cache(s,id,state); queue(id,state);
        broadcast(s,"state",{id,state},id);
      }else if(m.t==="impact"&&time-link.lastHit>=1000){
        link.lastHit=time; impact(s,id,m.target);
      }
      return;
    }
    link.last=time;
    if(m.t==="closed")return fail("Создатель закрыл лобби.");
    if(m.t==="full")return fail("В этом лобби уже 6 игроков.");
    if(m.t==="welcome"&&s.phase==="connecting"&&m.id===s.id&&Array.isArray(m.roster)&&m.roster.length<MAX){
      ready(s);
      for(const p of m.roster)if(p)remember(s,p.id,p.nick);
      return;
    }
    if(s.phase!=="connected")return;
    if(m.t==="present")remember(s,m.id,m.nick);
    else if(m.t==="gone"&&validId(m.id))remove(s,m.id);
    else if(m.t==="state"&&s.names.has(m.id)){
      const state=clean(m.state);
      if(state)queue(m.id,state);
    }else if(m.t==="impact"&&m.target===s.id&&s.names.has(m.id)){
      push({type:"impact",id:m.id,target:s.id});
    }
  }
  function bind(s,conn) {
    const id=conn.peer;
    if(session!==s||!validId(id)||id===s.id||s.links.has(id))return conn.close();
    if(s.links.size>=MAX-1){
      conn.on("open",()=>{send({conn},"full");setTimeout(()=>conn.close(),250);});
      setTimeout(()=>conn.close(),1500); return;
    }
    const link={conn,last:now(),rate:now(),count:0,lastState:-1e9,lastHit:-1e9};
    s.links.set(id,link);
    conn.on("open",()=>{
      if(session!==s)return conn.close();
      link.last=now();
      if(!s.host)send(link,"hello",{nick:s.nick});
    });
    conn.on("data",wire=>receive(s,id,link,wire));
    conn.on("error",()=>closeLink(s,id,link));
    conn.on("close",()=>closeLink(s,id,link));
  }
  function boot(s,tries) {
    if(session!==s)return;
    if(typeof window.Peer!=="function"||typeof window.RTCPeerConnection!=="function")
      return fail("WebRTC недоступен в этом браузере. Попробуйте Chrome, Edge или Firefox.");
    // Operators can replace PeerServer/ICE config via a trusted script. No
    // custom credentials are distributed with the game.
    if(s.host)s.code=randomCode();
    const options=window.EW_ONLINE_CONFIG||{};
    const randomPeer=()=>Array.from(crypto.getRandomValues(new Uint8Array(16)),b=>b.toString(16).padStart(2,"0")).join("");
    const peer=new window.Peer(s.host?PREFIX+s.code:"earthwalk-svao-v1-player-"+randomPeer(),options);
    s.peer=peer;
    peer.on("open",id=>{
      if(session!==s||s.peer!==peer)return peer.destroy();
      if(!validId(id))return fail("Служба выдала неподдерживаемый идентификатор.");
      s.id=id;
      if(s.host)ready(s);
      else bind(s,peer.connect(PREFIX+s.code,{serialization:"raw",reliable:true}));
    });
    peer.on("connection",conn=>{
      if(s.host&&s.phase==="connected")bind(s,conn);
      else conn.close();
    });
    peer.on("error",error=>{
      if(session!==s||s.peer!==peer)return;
      if(s.host&&s.phase==="connecting"&&error.type==="unavailable-id"&&tries>0){
        s.peer=null;peer.destroy();return boot(s,tries-1);
      }
      if(error.type==="peer-unavailable")return fail("Лобби не найдено. Проверьте код и вкладку друга.");
      fail("Не удалось установить сетевую связь. Проверьте подключение и попробуйте ещё раз.");
    });
    peer.on("disconnected",()=>{if(session===s&&s.peer===peer)fail("Служба лобби отключилась. Создайте лобби заново.");});
    peer.on("close",()=>{if(session===s&&s.peer===peer)fail("Лобби закрылось.");});
  }
  function begin(host,nick,code="") {
    nick=nickOf(nick); code=typeof code==="string"?code.trim():"";
    if(!nick)return reset("error","Введите никнейм.");
    if(!host&&!/^[0-9]{4}$/.test(code))return reset("error","Введите четырёхзначный код лобби.");
    reset("connecting");
    const s={host,nick,code,created:now(),phase:"connecting",id:"",peer:null,
             links:new Map(),names:new Map(),states:new Map(),lastPublish:-1e9,lastImpact:-1e9};
    session=s;
    s.timer=setInterval(()=>{
      if(session!==s)return;
      const time=now();
      if(s.phase==="connecting"&&time-s.created>TTL)
        return fail("Не удалось подключиться за 20 секунд. Проверьте код и сеть.");
      for(const [id,link] of s.links){
        if(time-link.last>LINK_TTL){closeLink(s,id,link);link.conn.close();}
        else send(link,"ping");
      }
    },2500);
    try{boot(s,12);}catch(_){fail("Не удалось открыть сетевой сервис.");}
  }
  window.EarthWalkOnline=Object.freeze({
    create:nick=>begin(true,nick),
    join:(nick,code)=>begin(false,nick,code),
    leave:()=>reset("idle"),
    publish(raw) {
      const s=session,time=now();
      if(!s||s.phase!=="connected"||typeof raw!=="string"||raw.length>4096)return;
      let state;
      try{state=clean(JSON.parse(raw));}catch(_){return;}
      if(!state||time-s.lastPublish<(state.teleport?32:95))return;
      s.lastPublish=time;
      if(s.host){cache(s,s.id,state);broadcast(s,"state",{id:s.id,state});}
      else send(s.links.get(PREFIX+s.code),"state",{state});
    },
    impact(target) {
      const s=session,time=now();
      if(!s||s.phase!=="connected"||!s.names.has(target)||time-s.lastImpact<1000)return;
      s.lastImpact=time;
      if(s.host)impact(s,s.id,target);
      else send(s.links.get(PREFIX+s.code),"impact",{target});
    },
    drain() {
      const out=JSON.stringify([...events,...snapshots.values()]);
      events=[]; snapshots.clear(); return out;
    }
  });
  window.addEventListener("pagehide",()=>reset("idle"));
})();
