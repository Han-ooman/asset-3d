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
let onresize,onkeydown,onkeyup,onblur,innerWidth=1280,innerHeight=760,requestAnimationFrame=()=>{},devicePixelRatio=1
let el={},fake=()=>({style:{setProperty(){}},getContext:()=>new Proxy({measureText:()=>({width:80})},{get:(a,b)=>a[b]||(()=>{})})}),document={getElementById:n=>el[n]??=fake(),createElement:fake}
`+source+`
await load()
async function save(o,path){
 let q=o.clone();q.visible=true;q.position.set(0,0,0);q.rotation.set(0,0,0)
 q.traverse(m=>{if(m.isMesh&&m.material.isMeshLambertMaterial){let a=m.material;m.material=new THREE.MeshStandardMaterial({color:a.color,side:a.side,opacity:a.opacity,transparent:a.transparent})}})
 let del=[];q.traverse(m=>{if(m.isSprite)del.push(m)});del.forEach(m=>m.removeFromParent())
 const out='assets/'+path.replaceAll(' ','-')+'.glb'
 fs.mkdirSync(out.slice(0,out.lastIndexOf('/')),{recursive:true})
 fs.writeFileSync(out,Buffer.from(await new GLTFExporter().parseAsync(q,{binary:true,onlyVisible:true})))
}
await save(house.root,'interior/rumah/rumah-kampung')
await save(palace,'interior/keraton/ruang-keraton')
await save(mosque,'interior/jami/masjid-empat-pintu')
for(let v of vehicles)await save(v.obj,'kendaraan/'+v.name)
for(let p of people)await save(p.p,'karakter/npc/'+p.name)
`
await build({stdin:{contents,resolveDir:process.cwd()+'/src/world'},platform:'node',format:'esm',bundle:true,outfile:'scripts/.tmp.mjs'})
try{await import('./.tmp.mjs')}finally{fs.unlinkSync('scripts/.tmp.mjs')}
