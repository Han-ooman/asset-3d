import fs from 'node:fs'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
globalThis.self=globalThis;globalThis.createImageBitmap=async()=>({})
for(let key of ['Sambas-V2','Putri']){
 let g=await new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/Jelajah-'+key+'.glb')).buffer,'')
 g.scene.updateMatrixWorld(true)
 for(let n of ['Wajah','Tas','Baju','Kopiah','Samping','SepatuL']){
 let m=g.scene.getObjectByName(n);if(m){let b=new T.Box3().setFromObject(m);console.log(n,...[...b.min,...b.max].map(x=>x.toFixed(2))) }}
 let mixer=new T.AnimationMixer(g.scene)
 for(let a of g.animations){mixer.clipAction(a).play();mixer.update(.1);console.log(key,a.name,a.duration)}
}
