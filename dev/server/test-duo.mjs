import {DatabaseSync} from 'node:sqlite'
import {duo} from './worker/duo.mjs'
import assert from 'node:assert/strict'
import fs from 'node:fs'
const sql=new DatabaseSync(':memory:')
for(const f of fs.readdirSync('drizzle').filter(n=>n.endsWith('.sql')).sort())sql.exec(fs.readFileSync('drizzle/'+f,'utf8'))
const db={prepare:q=>({bind:(...v)=>({all:()=>({results:sql.prepare(q).all(...v)}),first:()=>sql.prepare(q).get(...v),run:()=>sql.prepare(q).run(...v)})})}
const call=async (body,expected=200)=>{
 const response=await duo(new Request('https://test.local/api/duo',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify(body)}),db)
 assert.equal(response.status,expected)
 return await response.json()
}
const a=await call({op:'create'}),join={op:'join',code:a.code},b=await call(join)
assert.notEqual(a.token,b.token)
await call(join,409)
const sync=(client,x)=>({...client,op:'sync',pos:{x,y:1,z:1,rot:0,gender:1,room:0,cycling:false,pin:'unused',name:'unused'}})
assert.equal((await call(sync(a,1))).peer,null)
const peer=(await call(sync(b,2))).peer
assert.equal(peer.x,1);assert(!peer.pin&&!peer.name)
assert.equal((await call(sync(a,3))).peer.x,2)
const signal={id:crypto.randomUUID(),sdp:"offer"}
await call({...sync(a,3),signal:{...signal,secret:"ignored"}})
assert.deepEqual((await call(sync(b,2))).peer.signal,signal)
await call(sync(a,3));assert.equal((await call(sync(b,2))).peer.signal,undefined)
await call(sync({...b,token:a.token},4),410)
await call(sync(b,700),400)
sql.exec('UPDATE duo SET tb=1')
assert.equal((await call(sync(a,3))).peer,null)
assert.equal((await call(sync(b,6))).peer.x,3)
await call({...b,op:'leave'})
const c=await call(join)
await call({...a,op:'leave'})
await call(sync(c,0),410)
console.log('Relay OK: 2 clients, room capacity, tokens, two-way updates, validation, stale client, reconnect, leave')
const x=await call({op:'create'}),y=await call({op:'create'})
const pub=(user,body)=>({...user,op:'public',name:'Hanafi',body})
await call(pub(x,'Halo Sambas'))
const feed=await call(pub(y))
assert.equal(feed.messages[0].body,'Halo Sambas')
assert.equal(feed.messages[0].mine,0)
assert(!JSON.stringify(feed).includes(x.code))
assert(!JSON.stringify(feed).includes(x.token))
await call(pub(x,'spam'),429)
await call(pub(y,y.code),400)
await call(pub({...y,token:x.token}),410)
sql.exec('UPDATE messages SET at=1')
assert.equal((await call(pub(y))).messages.length,0)
console.log('Cross-room public chat, expiry, rate limit and session isolation OK')
