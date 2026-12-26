import {rig,altitude,airTime,loadTime,duration} from '../src/world/motion.js'
import * as T from 'three'
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
globalThis.self=globalThis;globalThis.createImageBitmap=async()=>({})
for(const name of ['Jelajah-Putri','Jelajah-Sambas-V2']){
 const g=await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/'+name+'.glb')).buffer,'')
 const step=rig(g.scene,g),pos=k=>g.scene.getObjectByName(k).getWorldPosition(new T.Vector3())
 const hip=[]
 for(let i=0;i<8;i++){
  step(i?1/8:1,1.36)
  hip.push(pos('Hips').y)
  if(i===0||i===4)assert((pos('FootL').z-pos('FootR').z)*(pos('HandL').z-pos('HandR').z)<0)
  if(i===2)assert(pos('FootR').y>pos('FootL').y+.06)
 }
 assert(hip[1]<hip[0]&&hip[3]>hip[2])
 for(const t of [0,.055,.19,.325,.665,duration]){
  step(1/60,0,t)
  if(t===.325)assert(pos('HandL').y>pos('Head').y)
  if(t===.665||t===.055)assert(pos('Hips').y<.72)
 }
}
for(const fps of [30,60,120]){
 let peak=0,air=0
 for(let i=0;i<fps;i++){
  const y=altitude(i/fps)
  if(y>0)air++
  peak=Math.max(y,peak)
 }
 assert(Math.abs(air/fps-airTime)<=1/fps)
 assert(Math.abs(peak-1.1587)<.01)
 assert.equal(altitude(loadTime+airTime),0)
}
console.log('Both rigs and arc at 30/60/120 fps OK')
