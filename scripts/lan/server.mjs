import { createServer } from 'node:http';
import { networkInterfaces } from 'node:os';
import { randomBytes, randomInt } from 'node:crypto';
import { createReadStream, readFileSync, statSync } from 'node:fs';
import { Readable } from 'node:stream';
import { resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const CODE = /^[0-9]{4}$/;
const ID = /^[0-9a-f]{32}$/;
const MAX_ROOMS = 12, MAX_PLAYERS = 6, TIMEOUT = 45_000;
const PREFIX = '/__ew_lan/';
const UPSTREAM = 'https://septimath.github.io';
const BRIDGE = readFileSync(new URL('./bridge.js', import.meta.url));
const EXPIRED = 'Комната LAN закрыта или программа на компьютере создателя остановлена.';
const MIME = new Map(Object.entries({'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.wasm':'application/wasm','.pck':'application/octet-stream','.svg':'image/svg+xml','.png':'image/png','.txt':'text/plain; charset=utf-8'}));
const peersOf = room => Array.from(room.peers.values());
const peerEvent = p => ({type:'peer_join',id:p.id,nick:p.nick});

function snapshot(s) {
  if (!s || typeof s !== 'object' || !['walk','car','air','hidden'].includes(s.mode)) return null;
  const fields = ['x','y','z','yaw','pitch','roll','speed','model'];
  if (fields.some(k => !Number.isFinite(s[k])) || Math.abs(s.x)>1e6 || Math.abs(s.z)>1e6 ||
      Math.abs(s.y)>3000 || ['yaw','pitch','roll'].some(k=>Math.abs(s[k])>Math.PI+.001) ||
      s.speed<0 || s.speed>320 || !Number.isInteger(s.model) || s.model<0 ||
      s.model>(s.mode==='air'?2:3)) return null;
  const result = { mode:s.mode, airborne:s.airborne===true, boost:s.boost===true,
    teleport:s.teleport===true, space:[0,1,2].includes(s.space)?s.space:0 };
  for (const k of fields) result[k]=s[k];
  // RGB24, signed wheel angle, lamp bits, damage, four dents and four offsets.
  const limits=[0xffffff,127,7,255,0xffffffff,0xffffffff];
  if(s.mode==="car"&&Array.isArray(s.finish)&&s.finish.length===limits.length&&
     s.finish.every((n,i)=>Number.isInteger(n)&&n>=(i===1?-127:0)&&n<=limits[i]))
    result.finish=s.finish.slice();
  return result;
}

export function makeRooms(now = Date.now) {
  const rooms = new Map(), tokens = new Map();
  const fail = (message,code=400) => ({code,message});
  function apply(p,state,t) {
    if(!state)return;
    const kind=state.mode, vehicle=kind==='air'||kind==='car';
    if(vehicle&&state.space===2){
      // Wreck notifications must survive until each recipient polls, even
      // when a new actor sample arrives first. Never replay to late joiners.
      p.parked.delete(kind);
      for(const other of p.room.peers.values())if(other!==p)
        other.bursts.set(p.id+kind,{type:'snapshot',id:p.id,state});
    }else if(vehicle&&state.space===1){
      p.parked.set(kind,{state,t});
    }else{
      if(vehicle)p.parked.delete(kind);
      p.state=state;
      p.lastState=t;
    }
  }
  function close(p) {
    const r=p.room;
    if(p.host) {
      rooms.delete(r.code);
      for (const other of r.peers.values()) tokens.delete(other.token);
      r.peers.clear();
    } else {
      tokens.delete(p.token);
      r.peers.delete(p.id);
      for (const other of r.peers.values()) {
        for(const kind of ['car','air'])other.bursts.delete(p.id+kind);
        event(other,{type:'peer_leave',id:p.id});
      }
    }
  }
  function event(p,e) {
    if(p.events.length>=32) p.events.shift();
    p.events.push(e);
  }
  function cleanup() {
    const cutoff=now()-TIMEOUT;
    for (const p of tokens.values()) if(p.last < cutoff) close(p);
  }
  function handle(route,body) {
    const t=now();
    if(route==='create'||route==='join') {
      const name=typeof body.nick==='string' ?
        Array.from(body.nick.normalize('NFC').replace(/[\p{C}\p{Z}\s]+/gu,' ').trim()).slice(0,22).join('') : '';
      if(!name) return fail('Введите никнейм.');
      const host=route==='create';
      let r;
      if(host) {
        if(rooms.size>=MAX_ROOMS) return fail('На этом компьютере уже слишком много комнат.',429);
        let code;
        do { code=String(randomInt(10000)).padStart(4,'0'); } while(rooms.has(code));
        r={code,peers:new Map()};
        rooms.set(code,r);
      } else {
        if(typeof body.code!=='string'||!CODE.test(body.code)) return fail('Введите четыре цифры кода.');
        r=rooms.get(body.code);
        if(!r) return fail('На этом LAN-сервере нет комнаты с таким кодом.',404);
        if(r.peers.size>=MAX_PLAYERS) return fail('В комнате уже 6 игроков.',409);
      }
      const p={id:randomBytes(16).toString('hex'),token:randomBytes(16).toString('hex'),room:r,
        nick:name,host,events:[],last:t,lastStep:0,lastState:0,lastImpact:0,state:null,parked:new Map(),bursts:new Map(),seen:new WeakMap()};
      const events=[{type:'status',phase:'connected',code:r.code,id:p.id,host}];
      for(const other of r.peers.values()) {
        events.push(peerEvent(other));
        event(other,peerEvent(p));
      }
      r.peers.set(p.id,p);
      tokens.set(p.token,p);
      return {ok:true,token:p.token,events};
    }
    const p=typeof body.token==='string'&&ID.test(body.token)?tokens.get(body.token):null;
    if(!p) return fail(EXPIRED,404);
    if(route==='leave') {close(p);return {ok:true};}
    if(route!=='step') return fail('Неизвестный запрос LAN.',404);
    if(t-p.lastStep<40) return fail('Слишком много запросов.',429);
    p.lastStep=t;p.last=t;
    if(Array.isArray(body.extras)&&body.extras.length<=4){
      for(const raw of body.extras){
        const extra=snapshot(raw);
        if(extra?.space>0&&(extra.mode==='air'||extra.mode==='car'))apply(p,extra,t);
      }
    }
    apply(p,snapshot(body.state),t);
    const target=typeof body.hit==='string'&&ID.test(body.hit)?p.room.peers.get(body.hit):null;
    if(target&&target!==p&&t-p.lastImpact>=1000) {
      p.lastImpact=t;
      event(target,{type:'impact',id:p.id,target:target.id});
    }
    const events=p.events.splice(0);
    events.push(...p.bursts.values());
    p.bursts.clear();
    for(const other of p.room.peers.values()) {
      if(other===p)continue;
      // A repeated HTTP poll is not new movement. Replaying stale samples
      // would reset prediction, and keep abandoned vehicles alive forever.
      function deliver(state,at){
        if(!state||t-at>=1450||p.seen.has(state))return;
        p.seen.set(state,true);
        events.push({type:'snapshot',id:other.id,state});
      }
      deliver(other.state,other.lastState);
      for(const item of other.parked.values())deliver(item.state,item.t);
    }
    return {ok:true,events};
  }
  return {handle,cleanup};
}

function json(res,status,data) {
  res.writeHead(status,{'content-type':'application/json; charset=utf-8','cache-control':'no-store','x-content-type-options':'nosniff'});
  res.end(JSON.stringify(data));
}
async function readJSON(req) {
  if(Number(req.headers['content-length']||0)>4096) return null;
  const chunks=[];
  let size=0;
  for await (const c of req) {
    size+=c.length;
    if(size>4096) return null;
    chunks.push(c);
  }
  try { const d=JSON.parse(Buffer.concat(chunks).toString()); return d&&typeof d==='object'&&!Array.isArray(d)?d:null; }
  catch { return null; }
}

function adaptIndex(html) {
  const online=/<script src="\.\/ew-online-[a-f0-9]+\.js"><\/script>/;
  if(!online.test(html)) throw new Error('Published game has no recognized online bridge.');
  return html.replace(online,'<script src="/__ew_lan/bridge.js"></script>')
             .replace(/<script src="\.\/peerjs-[^"]+"><\/script>/,'');
}
function addresses() {
  try {return Object.values(networkInterfaces()).flat().filter(Boolean).filter(n=>n.family==='IPv4'&&!n.internal).map(n=>n.address);}
  catch {return [];}
}
export function createLan({port=8787,bind='0.0.0.0',siteDir=process.env.EW_LAN_SITE_DIR||''} = {}) {
  const rooms=makeRooms();
  const baseDir=siteDir ? resolve(siteDir) : '';
  const guard=new Map();
  let onlineIndex=null;
  const localIPs=addresses();
  const timer=setInterval(()=>{rooms.cleanup();for(const [ip,row] of guard) if(row.end<Date.now()) guard.delete(ip);},5000);
  timer.unref();
  const server=createServer(async (req,res)=>{
    const accepted=['localhost','127.0.0.1',req.socket.localAddress,...localIPs];
    const host=req.headers.host;
    const allowed=accepted.some(h=>host===h||host===h+':'+port);
    if(!allowed)return json(res,421,{message:'Откройте LAN-адрес из окна запуска.'});
    let request;
    try {request=new URL(req.url,'http://'+host);}catch{return json(res,400,{message:'Некорректный адрес.'});}
    const path=request.pathname;
    if(path.startsWith(PREFIX)) {
      if(req.method==='GET'&&path===PREFIX+'bridge.js') {
        res.writeHead(200,{'content-type':'application/javascript; charset=utf-8','cache-control':'no-store'});res.end(BRIDGE);return;
      }
      const route=path.slice(PREFIX.length);
      if(req.method!=='POST'||!['create','join','step','leave'].includes(route))return json(res,404,{message:'Неизвестный запрос.'});
      const origin=req.headers.origin;
      if((origin&&origin!=='http://'+host)||req.headers['sec-fetch-site']==='cross-site')
        return json(res,403,{message:'Откройте игру с адреса LAN.'});
      if(route==='create'||route==='join') {
        const ip=req.socket.remoteAddress||'';
        const cur=guard.get(ip);
        const entry=cur&&cur.end>Date.now()?cur:{count:0,end:Date.now()+20_000};
        if(++entry.count>8)return json(res,429,{message:'Слишком много попыток. Подождите несколько секунд.'});
        guard.set(ip,entry);
      }
      const body=await readJSON(req).catch(()=>null);
      if(!body)return json(res,400,{message:'Некорректные данные.'});
      const result=rooms.handle(route,body);
      return json(res,result.code||200,result);
    }
    if(req.method!=='GET'&&req.method!=='HEAD')return json(res,405,{message:'Метод не поддерживается.'});
    if(path==='/'){res.writeHead(302,{location:'/GG/'});res.end();return;}
    // Serve or proxy only the authorized EarthWalk origin, never a URL from a client.
    if(!/^\/GG\/[A-Za-z0-9/_.-]*$/.test(path)||path.split('/').some(p=>p==='..'||p==='.'))
      return json(res,404,{message:'Файл не найден.'});
    try {
      if(path==='/GG/'||path==='/GG/index.html') {
        if(!onlineIndex) {
          onlineIndex=(async()=>{
            if(baseDir) return adaptIndex(readFileSync(resolve(baseDir,'index.html'),'utf8'));
            const upstream=await fetch(UPSTREAM+'/GG/',{signal:AbortSignal.timeout(20000),redirect:'error'});
            if(!upstream.ok)throw new Error('OTRADES returned '+upstream.status);
            return adaptIndex(await upstream.text());
          })().catch(e=>{onlineIndex=null;throw e;});
        }
        const html=await onlineIndex;
        res.writeHead(200,{'content-type':'text/html; charset=utf-8','cache-control':'no-store'});
        res.end(req.method==='HEAD'?undefined:html);return;
      }
      const rel=path.slice(4);
      if(baseDir) {
        const name=resolve(baseDir,rel);
        if(!name.startsWith(baseDir+sep)||!statSync(name).isFile())return json(res,404,{message:'Файл не найден.'});
        const type=MIME.get(name.slice(name.lastIndexOf('.')))||'application/octet-stream';
        res.writeHead(200,{'content-type':type,'content-length':statSync(name).size});
        if(req.method==='HEAD')res.end();else createReadStream(name).pipe(res);
        return;
      }
      const upstream=await fetch(UPSTREAM+path,{method:req.method,signal:AbortSignal.timeout(45000),redirect:'error'});
      const type=upstream.headers.get('content-type')||'application/octet-stream';
      res.writeHead(upstream.status,{'content-type':type,'cache-control':'public,max-age=7200'});
      if(upstream.body)Readable.fromWeb(upstream.body).on('error',()=>res.destroy()).pipe(res);else res.end();
    } catch(err) {
      if(!res.headersSent)json(res,502,{message:'Не удалось загрузить игру. Проверьте интернет у компьютера, который запустил LAN.'});
      else res.destroy();
    }
  });
  server.on('close',()=>clearInterval(timer));
  return {server,port,bind};
}
if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)) {
  const value=process.argv.find(x=>x.startsWith('--port='))?.split('=')[1]||'8787';
  const port=Number(value);
  if(!Number.isInteger(port)||port<1024||port>65535){console.error('Choose a port between 1024 and 65535.');process.exit(1);}
  const {server,bind}=createLan({port});
  server.on('error',e=>{console.error(e.code==='EADDRINUSE'?'This port is busy. Close the other OTRADES LAN window.':e.message);process.exitCode=1;});
  server.listen(port,bind,()=>{
    console.log('\nOTRADES LAN is running. Keep this window open.');
    console.log('Open on this PC: http://127.0.0.1:'+port+'/');
    const ips=addresses();
    for(const ip of ips)console.log('Friend on the same Wi-Fi: http://'+ip+':'+port+'/');
    if(!ips.length)console.log('If no Wi-Fi address is shown, see IPv4 under Wi-Fi in ipconfig.');
    console.log('Open Multiplayer, create a room and share its four-digit code.\n');
  });
}
