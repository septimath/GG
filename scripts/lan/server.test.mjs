import { test } from 'node:test';
import assert from 'node:assert/strict';
import { makeRooms } from './server.mjs';

test('LAN rooms, equal player access, snapshots, addressed collision, expiry',()=>{
  let time=10000;
  const relay=makeRooms(()=>time);
  const room=relay.handle('create',{nick:'Хозяин'});
  const code=room.events[0].code;
  const friend=relay.handle('join',{nick:'Друг',code});
  const other=relay.handle('join',{nick:'Ещё один',code});
  assert.match(code,/^[0-9]{4}$/);
  assert.equal(friend.events[1].nick,'Хозяин');
  assert.equal(relay.handle('join',{nick:'No',code:'bad'}).code,400);
  assert.equal(relay.handle('step',{token:'nope'}).code,404);
  const s={x:32,y:150,z:56,yaw:.2,pitch:0,roll:0,speed:90,mode:'air',model:1,airborne:true};
  assert.equal(relay.handle('step',{token:friend.token,state:s}).ok,true);
  assert.equal(relay.handle('step',{token:friend.token,state:s}).code,429);
  const synced=relay.handle('step',{token:room.token});
  assert.equal(synced.events.some(e=>e.type==='snapshot'&&e.state.airborne&&e.state.x===32),true);
  time+=180;
  const hostId=room.events[0].id;
  assert.equal(relay.handle('step',{token:friend.token,hit:hostId}).ok,true);
  assert.equal(relay.handle('step',{token:other.token}).events.some(e=>e.type==='impact'),false);
  assert.equal(relay.handle('step',{token:room.token}).events.some(e=>e.type==='impact'&&e.target===hostId),true);
  relay.handle('leave',{token:other.token});
  time+=180;
  assert.equal(relay.handle('step',{token:room.token}).events.some(e=>e.type==='peer_leave'),true);
  relay.handle('leave',{token:room.token});
  assert.equal(relay.handle('step',{token:friend.token}).code,404);
  const abandoned=relay.handle('create',{nick:'Лобби без игроков'});
  time+=46000;relay.cleanup();
  assert.equal(relay.handle('step',{token:abandoned.token}).code,404);
});

test('polls preserve bursts separately from actors, parked vehicles and later arrivals',()=>{
  let time=9000;
  const relay=makeRooms(()=>time);
  const host=relay.handle('create',{nick:'A'});
  const join=()=>relay.handle('join',{nick:'B',code:host.events[0].code});
  const guest=join();
  const step=(p,state,extras)=>{
    time+=70;
    return relay.handle('step',{token:p.token,state,extras}).events.filter(e=>e.type==='snapshot').map(e=>e.state);
  };
  const walk={x:3,y:150,z:2,yaw:.2,pitch:0,roll:0,speed:0,mode:'walk',model:0,space:0};
  const empty={...walk,mode:'car',space:1,airborne:true,model:2};
  const air={...walk,mode:'air',space:1};
  step(host,walk,[empty,air]);
  assert.deepEqual(step(guest).map(s=>s.mode),['walk','car','air']);
  assert.deepEqual(step(guest),[]);
  step(host,null,[{...empty,space:2,roll:.5}]);
  step(host,{...walk,x:12});
  assert.deepEqual(step(guest).map(s=>[s.mode,s.space,s.x]),[['car',2,3],['walk',0,12]]);
  const late=join();
  assert.deepEqual(step(late).map(s=>s.mode),['walk','air']);
  step(host,{...air,space:0});
  assert.deepEqual(step(join()).map(s=>s.space),[0]);
  time+=1451;
  assert.deepEqual(step(join()),[]);
});

test('optional vehicle finish accepts exactly six bounded integers on road frames',()=>{
  let time=9000;
  const relay=makeRooms(()=>time);
  const host=relay.handle('create',{nick:'A'});
  const guest=relay.handle('join',{nick:'B',code:host.events[0].code});
  const car={x:2,y:135,z:0,yaw:0,pitch:0,roll:0,speed:1,mode:'car',model:0};
  function receive(finish,mode='car'){
    time+=110;
    relay.handle('step',{token:host.token,state:{...car,mode,finish}});
    return relay.handle('step',{token:guest.token}).events.find(e=>e.type==='snapshot').state.finish;
  }
  const pack=[0xa23315,-127,7,255,0xffffffff,0x12345678];
  assert.deepEqual(receive(pack),pack);
  assert.equal(receive(pack,'walk'),undefined);
  for(const invalid of [null,{},[1],pack.concat(0),...[0x1000000,-128,8,256,0.5,0x100000000].map((v,i)=>pack.map((x,j)=>i===j?v:x))])
    assert.equal(receive(invalid),undefined);
});
