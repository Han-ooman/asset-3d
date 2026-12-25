import fs from 'fs';import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';import * as T from 'three'
const g=(await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/map.glb')).buffer,'')).scene
g.updateMatrixWorld()
for(const n of g.children.filter(o=>/^(Titian|Dermaga|Daratan|Jembatan|Sampan$|Rumah_kampung$|Rumah_tepian$|Riak)/.test(o.name))){
function bounds(m){let b=new T.Box3().setFromObject(m);return [...b.min,...b.max].map(v=>v.toFixed(2)).join(' ')}
console.log(n.name,bounds(n))
if(/^(Daratan|Dermaga|Titian$|Riak)/.test(n.name))n.traverse(m=>{if(m.isMesh)console.log(' ',m.material.name,m.geometry.attributes.position.count,bounds(m))})
}
let m=g.getObjectByName('Daratan').children.find(t=>t.material.name==='river')
let v=m.geometry.attributes.position
console.log([...new Set(Array.from({length:v.count},(_,i)=>new T.Vector3().fromBufferAttribute(v,i).applyMatrix4(m.matrixWorld)).filter(p=>p.y> -1.2).map(p=>[p.x,-p.z].map(Math.round).join(',')))].join(' '))
let h=g.children.filter(n=>n.name.startsWith('Rumah'));console.log(h.length,h.slice(0,13).map(n=>[n.position.x,-n.position.z,n.scale.x].map(q=>q.toFixed(1))))
