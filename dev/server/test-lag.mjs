import {duo as backend} from './worker/duo.mjs'
import {duo} from '../game/src/world/duo.js'
import {DatabaseSync} from 'node:sqlite'
import assert from 'node:assert/strict'
import fs from 'node:fs'
const sql=new DatabaseSync(':memory:')
for(const f of fs.readdirSync('drizzle').filter(n=>n.endsWith('.sql')).sort())sql.exec(fs.readFileSync('drizzle/'+f,'utf8'))
const db={prepare:q=>({bind:(...v)=>({first:()=>sql.prepare(q).get(...v),run:()=>sql.prepare(q).run(...v)})})}
let lost=false,drop=false,i=0
globalThis.fetch=async (_url,opts)=>{
 const delay=[130,280,440,180][i++%4]
 const reply=await backend(new Request('https://game.local/api/duo',opts),db)
 await new Promise(r=>setTimeout(r,delay))
 if(drop&&!lost){lost=true;throw Error('temporary loss')}
 return reply
}
let current
globalThis.document={getElementById:id=>current.ui[id]??={dataset:{},firstElementChild:{insertAdjacentHTML(){}},isConnected:true}}
function make(x){
 const c={ui:{},p:{x,y:0,z:0,rot:0,room:0,gender:1,cycling:false}}
 const api=duo(()=>{},()=>{},()=>c.p,p=>c.other=p,()=>c.other=null,()=>{},()=>{},()=>{})
 current=c;api.panel();c.api=api;return c
}
const A=make(1)
await A.ui.newRoom.onclick()
const B=make(5);B.ui.duoInput={}
B.ui.duoInput.value=A.ui.roomKey.textContent
await B.ui.joinRoom.onclick()
const wait=ms=>new Promise(r=>setTimeout(r,ms))
await wait(3000);assert.equal(A.other.x,5);assert.equal(B.other.x,1)
drop=true;await wait(600);assert(lost);assert(A.other&&B.other)
A.p.x=11;B.p.cycling=true;await wait(2300)
assert.equal(B.other.x,11);assert.equal(A.other.cycling,true)
B.api.close();await wait(2300);assert.equal(A.other,null)
A.api.close();console.log('Client pair OK: create, join, movement, cycling, leave')
