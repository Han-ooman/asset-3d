import assert from 'node:assert/strict'
import {makeHouse} from '../src/world/house.js'
import {mosqueFloor} from '../src/systems/physics.js'
import {style} from '../src/world/clothes.js'
import {repaint,palette} from '../src/race/colors.js'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import fs from 'node:fs'
for(let i=0;i<3;i++){
 const house=makeHouse(i),q=[[0,-23]],seen=new Set()
 let bed=false,table=false
 while(q.length){
  const [a,b]=q.pop(),x=a/5,y=b/5
  if(!house.valid(x,y)||seen.has(a+','+b))continue
  seen.add(a+','+b)
  if(y>1.65&&Math.hypot(x+5.62*house.sign,y-4)<3.45)bed=true
  if(Math.hypot(x-4.55*house.sign,y-1.48)<3.05)table=true
  q.push([a+1,b],[a-1,b],[a,b+1],[a,b-1])
 }
 assert(bed&&table)
}
assert.equal(mosqueFloor(-7.9,1,2),-1)
let old=0
for(let j=0;j<22;j++){old=mosqueFloor(-8.8,-2.44+j*.35,old);assert(Math.abs(old-(j+1)*.2)<.001)}
const avatar=new T.Mesh(new T.BoxGeometry(),new T.MeshBasicMaterial());avatar.name='Baju'
style(avatar,[1,0,0]);const other=avatar.clone();style(other,[2,0,0]);assert.notEqual(avatar.material.color.getHex(),other.material.color.getHex())
const model=(await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/bidar.glb')).buffer,'')).scene
for(let i=0;i<5;i++){
 const b={o:model.clone()};repaint(b,i,T)
 const color=b.o.getObjectByName('Bidar').geometry.attributes.color
 assert(Array.from({length:color.count},(_,j)=>new T.Color().fromBufferAttribute(color,j).getHex()).includes(palette[i]))
}
console.log('Three layouts reachable, 22 stairs, wardrobe isolation and five hull colors OK')
