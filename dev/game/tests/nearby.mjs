import {nearby,closestPlayers} from '../src/world/nearby.js'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {webcrypto} from 'node:crypto'
import {BroadcastChannel} from 'node:worker_threads'
globalThis.self=globalThis;globalThis.createImageBitmap=async()=>({});globalThis.BroadcastChannel=BroadcastChannel
globalThis.innerWidth=800
if(!globalThis.crypto)globalThis.crypto=webcrypto
const models=await Promise.all(['Sambas-V2','Putri'].map(key=>new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/Jelajah-'+key+'.glb')).buffer,'')))
const stub=()=>({append(){},style:{},getContext(){return {beginPath(){},arc(){},fill(){}}}})
globalThis.document={createElement:stub,getElementById:stub}
const here={room:0,x:0,y:0,z:0,gender:0,rot:0}
function make(){
 const scene=new T.Scene();let toggle
 const api=nearby(scene,models,(a,b,c,d,e,f)=>toggle=f,()=>{},()=>{})
 api.panel();toggle()
 return {scene,api,tick:(p)=>api.tick(.016,p,32),dots:()=>scene.children.filter(m=>m.isSprite&&m.visible)}
}
const wait=ms=>new Promise(r=>setTimeout(r,ms))
const a=make(),b=make()
try{
 b.tick({...here,gender:1,cycling:true,x:4});await wait(120)
 a.tick(here);assert.equal(a.dots().length,1)
 assert(a.dots()[0].position.y>2)
 await wait(120);b.tick({...here,room:2});await wait(120);a.tick(here)
 assert.equal(a.dots().length,0)
 const traffic=new BroadcastChannel('sambas-presence-1')
 for(let j=1;j<=100;j++)traffic.postMessage({...here,id:'user'+j,x:j*.15,cycling:j%2===1,gender:j%2})
 await wait(150);traffic.close();a.tick(here);assert.equal(a.dots().length,8)
 for(let i=0;i<80;i++)a.tick(here)
 console.log('100 simulated players, visible markers:',a.dots().length)
 const peers=new Map([[1,{...here,x:19,at:5500}],[2,{...here,x:18,at:5500}],[3,{...here,at:100}]])
 assert.deepEqual(closestPlayers(peers,here,6000).map(t=>t.id),[2])
 console.log('BroadcastChannel, radius, timeout and room separation OK')
}finally{a.api.stop();b.api.stop()}
