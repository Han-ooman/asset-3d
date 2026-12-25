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
assert.notEqual(a.token,b.token)
await call(join,409)
const sync=(client,x)=>({...client,op:'sync',pos:{x,y:1,z:1,rot:0,gender:1,room:0,cycling:false,pin:'unused',name:'unused'}})
assert.equal((await call(sync(a,1))).peer,null)
const peer=(await call(sync(b,2))).peer
assert.equal(peer.x,1);assert(!peer.pin&&!peer.name)
assert.equal((await call(sync(a,3))).peer.x,2)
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
