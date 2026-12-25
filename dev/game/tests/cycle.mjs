import {bicycle} from '../src/world/bicycle.js'
import * as T from 'three'
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
globalThis.self=globalThis;globalThis.createImageBitmap=async()=>({})
const V=T.Vector3
for(const file of ['Putri','Sambas-V2']){
 const g=await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/Jelajah-'+file+'.glb')).buffer,'')
 const hero=new T.Group(),cycle=new T.Group(),bike=bicycle(cycle)
 hero.scale.setScalar(1.19);hero.add(g.scene)
 const mixer=new T.AnimationMixer(g.scene)
 mixer.clipAction(g.animations[0]).play()
 let foot=0,palm=0
 const at=b=>b.getWorldPosition(new V())
 const loc=n=>cycle.worldToLocal(at(hero.getObjectByName(n)))
 for(let i=0;i<240;i++){
  bike.release();mixer.update(1/60);cycle.position.set(i*.04,.15,i*.01);cycle.rotation.y=i*.021
  bike.advance(.084);bike.pose(hero)
  assert(loc('Hips').distanceTo(new V(-.21,1,0))<.001)
  for(let j=0;j<2;j++){
   const s=j?-1:1,k=j?'R':'L'
   const goal=cycle.worldToLocal(at(bike.pedals[j])).add(new V(-.079,.164,0))
   foot=Math.max(foot,loc('Foot'+k).distanceTo(goal))
   palm=Math.max(palm,loc('Hand'+k).distanceTo(new V(.32,1.245,-s*.27)))
  }
 }
 console.log(file,foot,palm)
 assert(foot<.001 && palm<.001)
 const phase=bike.pedals[0].rotation.z;bike.advance(0);assert.equal(phase,bike.pedals[0].rotation.z)
}
