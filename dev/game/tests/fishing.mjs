import * as T from 'three'
import {chair,fish,tackle,floatHook,angling,sit} from '../src/world/fishing.js'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
import fs from 'node:fs'
import assert from 'node:assert/strict'
globalThis.self=globalThis;globalThis.createImageBitmap=async()=>({width:1,height:1})
globalThis.FileReader=class{async readAsArrayBuffer(b){this.result=await b.arrayBuffer();this.onloadend()}}
for(const [name,make] of Object.entries({Kursi:chair,Ikan:fish,Joran:tackle,Kail:floatHook})){
 const glb=await new GLTFExporter().parseAsync(make(),{binary:true})
 const {scene}=await new GLTFLoader().parseAsync(glb,'')
 assert(!new T.Box3().setFromObject(scene).isEmpty())
 fs.writeFileSync('/tmp/'+name+'.glb',new Uint8Array(glb))
}
for(const name of ['Jelajah-Putri','Jelajah-Sambas-V2']){
 const {scene}=await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/'+name+'.glb')).buffer,'')
 const g=new T.Group();g.add(scene);g.scale.setScalar(1.19);sit(g,-28)
 assert(Number.isFinite(g.position.y))
}
let saved=[];const a=angling(new T.Group(),()=>{},[],g=>saved.push(g)),button={style:{}}
a.start(-28)
for(let i=0;i<80&&!button.textContent?.includes('Tarik');i++)a.tick(.1,button)
assert.match(button.textContent,/Tarik/);a.pull();assert(a.reel);a.tick(1.7,button)
assert.equal(saved.length,1);assert.match(button.textContent,/Dapat ikan/);a.stop();assert(!a.fishing)
console.log('4 GLBs, both seated rigs and catch OK')
import {sunset} from '../src/world/sunset.js'
globalThis.innerWidth=1317;globalThis.innerHeight=617
globalThis.document={body:{append(){},classList:{add(){},remove(){}}},createElement:()=>({firstChild:{style:{}},lastChild:{}})}
const scene=new T.Scene(),land=new T.Group(),cam=new T.OrthographicCamera()
scene.background=new T.Color()
cam.position.set(-200,185,260)
const water=angling(land,()=>{},[]),dusk=sunset(scene,land,()=>{},()=>new T.Group(),()=>{},[],water)
water.start(-28);dusk.start(-28)
const view=()=>dusk.view(.05,cam,35,{},{},[],[],{x:0,z:1},0,1,12)
for(let i=0;i<45;i++)view()
const eye=view()
for(const pt of [new T.Vector3(-28,-.98,40.48),new T.Vector3(-28,2.1,37.76)]){
 pt.project(eye);assert(Math.abs(pt.x)<1&&Math.abs(pt.y)<1&&pt.z<1)
}
dusk.end();for(let i=0;i<45;i++)view()
assert.equal(view(),cam);assert(!water.fishing)
console.log('POV float, rod tip and exit OK')
import {schools,movingWater} from '../src/systems/river.js'
const waterMat=new T.MeshLambertMaterial()
movingWater(waterMat,[[[-112,-35],[112,-35]],[[-112,-85],[112,-85]],[[-112,70],[112,70]]])
const shader={...T.ShaderLib.lambert,uniforms:{}}
waterMat.onBeforeCompile(shader)
assert(shader.fragmentShader.includes('diffuseColor.a=mix'))
const swim=schools(land,(bank)=>bank,-35,-85)
swim(1)
const school=land.children.at(-1)
assert.equal(school.count,336)
assert(school.instanceMatrix.array.every(Number.isFinite))
const x=school.instanceMatrix.array[12];swim(2);assert.notEqual(x,school.instanceMatrix.array[12])
const src=fs.readFileSync('src/world/profile.js','utf8')
const user={}
const save=new Function('user','store',src.slice(src.indexOf(' function addFish'),src.indexOf(' return {addFish'))+';return addFish')(user,()=>{})
save(540);save(310)
assert.deepEqual(user.ember,{grams:850,count:2,last:310,best:540,weights:[310,540]})
console.log('84 fish, moving schools, shader injection and Ember totals OK')
