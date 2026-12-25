import fs from 'node:fs'
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js'
import { Box3 } from 'three'
const loader=new GLTFLoader()
let count=0
for(const path of fs.readdirSync('assets',{recursive:true}).filter(p=>p.endsWith('.glb'))){
 const {scene}=await loader.parseAsync(new Uint8Array(fs.readFileSync('assets/'+path)).buffer,'')
 const box=new Box3().setFromObject(scene)
 if(box.isEmpty()||![...box.min,...box.max].every(Number.isFinite))throw Error(path)
 count++
}
console.log(count,'GLB terbaca')
