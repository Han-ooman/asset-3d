import {movingWater} from '../src/systems/river.js'
globalThis.movingWater=movingWater
import fs from 'node:fs'
import assert from 'node:assert/strict'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import * as colors from '../src/race/colors.js'
Object.assign(globalThis,colors)
const model=(await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/bidar.glb')).buffer,'')).scene
const src=fs.readFileSync('src/race/main.js','utf8').replace(/^import .*$/gm,'').replace(/new T.WebGLRenderer.*$/m,'({setPixelRatio(){},setSize(){},render(){}})').replace("new GLTFLoader().load","loader.load")
for(let mobile of [false,true]){
 globalThis.sessionStorage={getItem:()=>JSON.stringify({name:'Hanafi',color:3,expires:Date.now()+60000}),removeItem(){}}
 let el={},w={parent:{champion:(label,color)=>{w.win={label,color}}},focus(){}},d={getElementById:id=>el[id]??={style:{},blur(){}},addEventListener(k,f){this[k]=f}}
 const engine=Function('T','MOBILE','window','document','devicePixelRatio','innerWidth','innerHeight','requestAnimationFrame','loader',src.trim().slice(0,-1)+';return {boats,frame,get time(){return prev},get state(){return state}}}')(T,mobile,w,d,1,800,450,()=>{},{load:(url,f)=>f({scene:model})})
 assert.equal(el.lane0.textContent,'02  ·  Hanafi')
 assert(engine.boats.every(b=>b.crew.length===8))
 assert.equal(typeof w.onkeydown,mobile?'undefined':'function')
 el.go.onclick()
 function step(n){while(n--)engine.frame(engine.time+20)}
 function tap(repeat=false){if(mobile)d.pointerdown({target:{closest:()=>null}});else w.onkeydown({code:'Space',repeat,preventDefault(){}})}
 step(160);assert.equal(engine.boats[0].x,0)
 tap();step(15);let v=engine.boats[0].v
 if(!mobile){tap(true);assert.equal(engine.boats[0].v,v)}
 el.pause.onclick();step(10);assert.equal(engine.state,'pause');el.go.onclick()
 for(let j=0;j<100&&engine.state==='run';j++){tap();step(15)}
 assert.equal(engine.state,'end');assert.match(w.win.label,/Hanafi/);assert.equal(w.win.color,3);console.log('Podium OK',mobile)
}
const denied={},page={getElementById:id=>denied[id]??={}}
globalThis.sessionStorage={getItem:()=>null,removeItem(){}}
Function('T','document','window',src)(T,page,{})
assert.match(denied.desc.textContent,/Daftar dahulu/)
console.log('Tanpa tiket tidak dapat memulai lomba')

