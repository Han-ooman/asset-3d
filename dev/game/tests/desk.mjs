import fs from 'node:fs'
import {build} from 'esbuild'
const source=(fs.readFileSync('src/world/main.js','utf8').split("const models=await Promise.all")[0]+"}")
.replace("new THREE.WebGLRenderer({canvas:$('c'),antialias:true,powerPreference:'high-performance'})","({shadowMap:{},render(){},setSize(){},setPixelRatio(){}})")
.replace("let loader=new GLTFLoader()","let loader={loadAsync:async path=>new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/'+path)).buffer,'')}")
const contents=`
const MOBILE=true
import fs from 'node:fs'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
globalThis.FileReader=class {async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer();this.onloadend?.()}}
const window={}
let onresize,onkeydown,onkeyup,onblur,innerWidth=1280,innerHeight=760,requestAnimationFrame=()=>{},devicePixelRatio=1
let el={},fake=()=>({style:{setProperty(){}},getContext:()=>new Proxy({measureText:()=>({width:80})},{get:(a,b)=>a[b]||(()=>{})})}),document={getElementById:n=>el[n]??=fake(),createElement:fake}
globalThis.document={...document,body:{append(){}},createElement:()=>({...fake(),firstChild:{},lastChild:{}})}
globalThis.Path2D=class{lineTo(){} closePath(){}}
`+source+`
await load()
import assert from 'node:assert/strict'
account={username:()=>'Hanafi',home:()=>1}
const huts=land.children.filter(o=>o.name.startsWith("Balai_terbuka"))
assert.equal(huts.length,2)
for(const hut of huts){
 const bounds=new THREE.Box3().setFromObject(hut,true),x=hut.position.x,y=-hut.position.z
 console.log(hut.name,bounds.min,bounds.max)
 assert(-bounds.min.z<9.25 && bounds.max.x<12.1)
 assert(walkable(x,y) && walkable(x,y-2.8) && !walkable(x+3.8,y))
 assert(walkable(x,10) && !walkable(x,10.95))
}
assert.equal(vehicles.length,3)
assert(!walkable(-9,-40));assert(walkable(-9,-37))
for(const [x,y] of docks){assert(walkable(x,y));if(x!==-9)assert(!walkable(x,y+3))}
assert.equal(houses.length,110)
visit(houses[0]);assert(walkable(0,-4));assert(!walkable(-5.6,4));leaveHouse()
console.log('110 houses, interior, 7 dock edges OK')
mainMenu();tick(0)
assert(!$('mainMenu').hidden)
$('mainMenu').hidden=true;resume()
let ticket
const sessionStorage={setItem:(k,v)=>ticket=JSON.parse(v)}
race();assert(!ticket)
registerRace();assert.equal(objective(),desk)
let queue=[[px,py]],visited=new Set()
for(let [a,b] of queue){
 if(Math.abs(a+9)>17||b>22||b< -16||visited.has(a+','+b)||!walkable(a,b))continue
 visited.add(a+','+b);px=a;py=b
 if(atDesk())break
 for(const [dx,dy] of [[.5,0],[-.5,0],[0,.5],[0,-.5]])queue.push([a+dx,b+dy])
}
assert(atDesk())
$('race').focus=()=>{}
context();assert.equal($('act').textContent,'Daftar Bidar')
multiplayer={isOnline:()=>false}
festival={open:(n,a,go)=>{$('joinBidar').onclick=()=>go(2,null)}}
action();assert(!ticket);$('joinBidar').onclick();assert.equal(ticket.name,'Hanafi')
console.log('Akses meja dari spawn dan pendaftaran OK',px,py)
`
await build({stdin:{contents,resolveDir:process.cwd()+'/src/world'},platform:'node',format:'esm',bundle:true,outfile:'tests/.tmp.mjs'})
try{await import('./.tmp.mjs')}finally{fs.unlinkSync('tests/.tmp.mjs')}

