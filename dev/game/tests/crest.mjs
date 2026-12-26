import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import {Visibility} from '../src/systems/visibility.js'
import {emblem} from '../src/world/detail.js'
import fs from 'node:fs'
import assert from 'node:assert/strict'
const g=(await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/map.glb')).buffer,'')).scene
g.updateMatrixWorld()
const root=g.children[0],gold=root.children.find(m=>m.material.name==='gold'),original=gold.geometry.index.count
emblem(root);emblem(root)
const crest=root.getObjectByName('Alwatzikhoebillah')
assert.equal(root.children.filter(o=>o.name===crest.name).length,1)
assert(crest.children.every(o=>o.geometry.type==='ExtrudeGeometry'&&o.geometry.attributes.position.array.every(Number.isFinite)))
console.log(new T.Box3().setFromObject(crest,true),gold.geometry.index.count,original)
assert(gold.geometry.index.count<original&&gold.geometry.index.count>0)
const v=new Visibility(),e=v.add(root)
const cam=new T.OrthographicCamera(-20,20,20,-20,.1,1200)
cam.position.set(-9,100,-140);cam.lookAt(-9,0,-18);cam.updateMatrixWorld()
const point=new T.Vector3(-9,0,-18)
v.update(cam,point,0,.5)
assert(e.alpha<.5)
v.restoreExterior()
assert(e.meshes.every(m=>m.material.opacity===1&&!m.material.transparent&&m.material.depthWrite))
v.update(cam,point,0,.5);assert(e.alpha<.5)
console.log('OK')
