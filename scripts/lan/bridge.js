/* Same-origin LAN bridge; used only when launched through EarthWalk LAN. */
(()=>{
  "use strict";
  let token="", seq=0, timer, events=[], snapshot=null, hit="", lastGood=0;
  const push=event=>{if(events.length>=100)events.shift();events.push(event);};
  const announce=(phase,message)=>push({type:"status",phase,message});
  const send=(route,body)=>fetch("/__ew_lan/"+route,{method:"POST",cache:"no-store",credentials:"omit",signal:AbortSignal.timeout(6500),
    headers:{"content-type":"application/json"},body:JSON.stringify(body)}).then(r=>r.json());
  function close(silent) {
    const old=token;
    ++seq;token="";snapshot=null;hit="";clearTimeout(timer);
    if(old)navigator.sendBeacon("/__ew_lan/leave",JSON.stringify({token:old}));
    if(!silent){events=[];announce("idle");}
  }
  async function pulse(epoch) {
    if(seq!==epoch||!token)return;
    const now=performance.now();
    try {
      const pending=hit;
      const answer=await send("step",{token,state:snapshot,hit:pending});
      if(seq!==epoch)return;
      if(!answer.ok&&answer.code!==429){close(true);announce("error",answer.message);return;}
      lastGood=performance.now();
      if(hit===pending)hit="";
      for(const e of answer.events||[])push(e);
    } catch {
      if(seq!==epoch)return;
      if(performance.now()-lastGood>22000){close(true);announce("error","Программа LAN недоступна. Проверьте окно у создателя.");return;}
    }
    timer=setTimeout(()=>pulse(epoch),Math.max(30,105-(performance.now()-now)));
  }
  async function begin(route,nick,code) {
    close(true);events=[];announce("connecting");
    const epoch=seq;
    try {
      const reply=await send(route,{nick,code});
      if(seq!==epoch) {
        if(reply.token)navigator.sendBeacon("/__ew_lan/leave",JSON.stringify({token:reply.token}));
        return;
      }
      if(!reply.ok){announce("error",reply.message);return;}
      token=reply.token;lastGood=performance.now();
      for(const e of reply.events||[])push(e);
      pulse(epoch);
    } catch {
      if(seq===epoch)announce("error","Не удалось подключиться к программе LAN.");
    }
  }
  window.EW_LOCAL_LAN=true;
  window.EarthWalkOnline=Object.freeze({
    create:nick=>begin("create",nick,""), join:(nick,code)=>begin("join",nick,code), leave:()=>close(false),
    publish(raw){try{snapshot=JSON.parse(raw);}catch{snapshot=null;}},
    impact(target){hit=target;},
    drain(){const queued=events;events=[];return JSON.stringify(queued);}
  });
  addEventListener("pagehide",()=>close(true));
})();
