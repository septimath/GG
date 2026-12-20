import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import app from './worker.mjs';
const db=new DatabaseSync(':memory:');
db.exec(readFileSync(new URL('./0000_players.sql', import.meta.url),'utf8'));
const DB={prepare(sql){return {bind(...args){const stmt=db.prepare(sql);return {run:()=>({meta:stmt.run(...args)}),all:()=>({results:stmt.all(...args)})}}}}};
let now=0;Date.now=()=>now;
const req=async data=>(await app.fetch(new Request('https://example.org/players',data?{method:'POST',headers:{origin:'https://septima.site'},body:JSON.stringify(data)}:{}),{DB})).json();
const p={nick:'Тест',session:'a'.repeat(36)};
await req({...p,start:true});now=30000;await req({...p,ms:30000});assert.deepEqual((await req()).rows,[]);
now=100000;const q={nick:'тест',session:'b'.repeat(36)};await req({...q,start:true});now=130000;await req({...q,ms:30000});assert.deepEqual((await req()).rows,[['Тест',1]]);
assert.equal((await req({...p,ms:30000})).active,false);console.log('OK')
