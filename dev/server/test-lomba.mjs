import {DatabaseSync} from 'node:sqlite'
import {duo} from './worker/duo.mjs'
import assert from 'node:assert/strict'
import fs from 'node:fs'
const sql=new DatabaseSync(':memory:')
for(const f of fs.readdirSync('drizzle').filter(n=>n.endsWith('.sql')).sort())sql.exec(fs.readFileSync('drizzle/'+f,'utf8'))
const db={prepare:q=>({bind:(...v)=>({first:()=>sql.prepare(q).get(...v),run:()=>sql.prepare(q).run(...v)})})}
const call=async (body,expected=200)=>{
 const response=await duo(new Request('https://test.local/api/duo',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(body)}),db)
 assert.equal(response.status,expected)
 return await response.json()
}
const a=await call({op:'create'}),join={op:'join',code:a.code},b=await call(join)
let now=Date.now()
Date.now=()=>now
const send=(u,action,rest={},status=200)=>call({...u,op:'race',action,...rest},status)
const start=await send(a,'register',{name:'Ayu'})
const id=start.race.id
assert.equal(start.race.start-now,15000)
now+=14999
assert(!((await send(a,'poll',{id})).race.players.b))
now++
const alone=(await send(a,'poll',{id})).race
assert(alone.players.b.bot&&alone.players.c.bot)
await send(b,'register',{name:'Ali'},409)
now+=91000
const one=(await send(b,'register',{name:'Ali'})).race
now+=4000
const two=(await send(a,'register',{name:'Ayu'})).race
assert.equal(two.id,one.id);assert.equal(two.start,one.start)
now=two.start
for(let n=1;n<=135;n++){
 now+=250
 for(let u of [b,a]){
 const r=(await send(u,'poll',{id:one.id,taps:u===b?n:Math.floor(n/2)})).race
 assert.equal(r.players.b.name,'Ali')
 if(n===135){
  assert(r.players.b.finish>0&&r.players.b.finish<r.players.a.finish)
  console.log('Finish times',r.players.a.finish,r.players.b.finish,r.players.c.finish)
 }
 }
}
const push=(u,water,room=0)=>call({...u,op:'sync',pos:{x:3,y:1,z:9,room,rot:1,water}})
await push(a,1);assert.equal((await push(b,2)).peers[0].water,1)
assert.equal((await push(a,0,14)).peers[0].water,2)
assert.equal((await push(b,0,14)).peers[0].room,14)
console.log('15s deadline, bots, shared start, two clients, boats, houses OK')
now+=100000
const selection=await send(a,'register',{name:'Merah',color:2})
const inspect=await send(b,'inspect')
assert.equal(inspect.race.players.a.color,2)
assert.equal(Object.keys(inspect.race.players).length,1)
await send(b,'register',{name:'Sama',color:2},409)
await send(b,'register',{color:8},400)
const pair=await send(b,'register',{name:'Hijau',color:3})
assert.equal(pair.race.players.b.color,3)
now=pair.race.start
const ready=await send(a,'poll',{id:selection.race.id})
assert.equal(new Set(Object.values(ready.race.players).map(p=>p.color)).size,5)
now+=47000
const leader=await send(a,'poll',{id:selection.race.id})
assert(leader.race.winner)
assert.equal((await send(b,'poll',{id:selection.race.id})).race.winner,leader.race.winner)
console.log('Team slots, color conflict, bots and shared winner OK')
