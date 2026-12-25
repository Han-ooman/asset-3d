import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import fs from 'node:fs'
import assert from 'node:assert'
import {Visibility,obstacle} from '../src/systems/visibility.js'
const g=(await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('dist/map.glb')).buffer,'')).scene
const v=new Visibility(),c=new T.OrthographicCamera(-20,20,20,-20,.1,1200)
for(let o of g.children)if(obstacle.test(o.name))v.add(o)
const hut=v.entries.find(e=>e.root.name.startsWith('Balai')&&e.root.position.x>0)
for(let i=0;i<4;i++){
 let a=Math.PI/4+i*Math.PI/2
 c.position.set(-260*Math.sin(a),185,260*Math.cos(a));c.lookAt(0,0,0)
 for(let d of [0,6]){
 let pt=new T.Vector3(11+d*Math.sin(a),.15,-12-d*Math.cos(a))
 for(let j=0;j<24;j++)v.update(c,pt,0,.03)
 console.log(i,d,hut.alpha);assert(hut.alpha<.22)
 }
 for(let j=0;j<26;j++)v.update(c,new T.Vector3(-9,.15,12),0,.03)
 assert.equal(hut.alpha,1)
}
console.log(v.entries.length,'objects checked')
import {garden,mosqueFloor,palaceBlocked,junction} from '../src/systems/physics.js'
assert(!g.children.some(o=>o.name.startsWith('Tenda')))
assert(g.children.some(o=>o.name.startsWith('Daratan')))
assert(garden(-18,11,.4,0)&&garden(4,-26,.35,0)&&!garden(-9,11,.34,0))
assert(junction(39,-98)&&!junction(57,-98))
for(const y of [6,12,18])for(let x=-7;x<=7;x+=.1)assert(!palaceBlocked(x,y))
for(let y=-9;y<20;y+=.07)assert(!palaceBlocked(0,y))
let floor=0
function walk(x,y){floor=mosqueFloor(x,y,floor);assert(floor>=0,'blocked '+x+','+y)}
for(let i=0;i<=100;i++)walk(-8.8,-4+i*.1)
assert.equal(floor,4.4)
for(let i=0;i<=90;i++)walk(-8.8+i*.1,6)
for(let i=90;i>=0;i--)walk(-8.8+i*.1,6)
for(let i=100;i>=0;i--)walk(-8.8,-4+i*.1)
assert.equal(floor,0)
let interior=(await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('dist/jami.glb')).buffer,'')).scene
for(const o of interior.children.slice(0,2)){
 o.position.z*=-1;o.rotateOnWorldAxis(new T.Vector3(0,1,0),Math.PI)
 const box=new T.Box3().setFromObject(o,true)
 console.log(o.name,box.min.toArray(),box.max.toArray())
 assert(box.min.z>4)
}
console.log('Tests passed')
import {gates,solar,reference,northAngle,sx,sy} from '../src/systems/compass.js'
assert.equal(gates.length,4)
for(const [,,name,a,b] of gates)assert.equal(mosqueFloor(a/sx,b/sy,0),0,name)
assert(Math.abs(Math.sin(northAngle(reference))-Math.sin(65*Math.PI/180))<1e-6)
assert(solar(7).z<0&&solar(17).z>0&&solar(12).elevation===90&&!solar(19).above)
console.log('Compass, solar path and gate floors OK')
