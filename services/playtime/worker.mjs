const origins = new Set(['https://septima.site','https://www.septima.site','https://septimath.github.io']);
export default {
  async fetch(request,{DB}) {
    const url = new URL(request.url);
    const origin = request.headers.get('Origin');
    const headers = {'Cache-Control':'no-store','Vary':'Origin'};
    if (origins.has(origin)) headers['Access-Control-Allow-Origin'] = origin;
    const reply = (body,status=200) => Response.json(body,{headers,status});
    if (url.pathname==='/' && request.method==='GET') return reply({game:'OTRADES',unit:'min'});
    if (url.pathname!=='/players') return reply({},404);
    if (request.method==='GET') {
      const page=Number(url.searchParams.get('page')||0);
      if (!Number.isSafeInteger(page) || page<0 || page>100000) return reply({},400);
      const {results}=await DB.prepare('SELECT nick, CAST(played_ms/60000 AS INTEGER) AS minutes FROM players WHERE played_ms>=60000 ORDER BY played_ms DESC,name_key LIMIT 11 OFFSET ?').bind(page*10).all();
      return reply({rows:results.slice(0,10).map(p=>[p.nick,p.minutes]),more:results.length>10});
    }
    if (request.method!=='POST' || !origins.has(origin)) return reply({},403);
    if (Number(request.headers.get('Content-Length')||0)>512) return reply({},413);
    const input = await request.json().catch(()=>null);
    if (!input || typeof input.nick!=='string'||typeof input.session!=='string'||!/^[a-f0-9-]{36}$/.test(input.session)) return reply({},400);
    const nick=input.nick.normalize('NFC').replace(/[\p{C}\p{Z}\s]+/gu,' ').trim();
    if (!nick || Array.from(nick).length>22) return reply({},400);
    const key=nick.toLowerCase(), now=Date.now();
    if (input.start===true) {
      await DB.prepare(`INSERT INTO players(name_key,nick,last_ms,session) VALUES(?,?,?,?)
        ON CONFLICT(name_key) DO UPDATE SET last_ms=excluded.last_ms,session=excluded.session
        WHERE players.last_ms<=excluded.last_ms`).bind(key,nick,now,input.session).run();
    } else {
      if (!Number.isSafeInteger(input.ms)||input.ms<0||input.ms>45000) return reply({},400);
      const result=await DB.prepare(`UPDATE players SET played_ms=played_ms+min(?,?-last_ms),last_ms=?
        WHERE name_key=? AND session=? AND last_ms<=?`).bind(input.ms,now,now,key,input.session,now).run();
      if (!result.meta.changes) return reply({active:false});
    }
    return reply({active:true});
  }
};
