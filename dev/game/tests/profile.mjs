import {rig} from '../src/world/motion.js'
globalThis.rig=rig
import * as T from 'three'
import {clone} from 'three/addons/utils/SkeletonUtils.js'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {webcrypto} from 'node:crypto'
globalThis.self=globalThis;globalThis.createImageBitmap=async()=>({})
const models=await Promise.all(['Sambas-V2','Putri'].map(key=>new GLTFLoader().parseAsync(new Uint8Array(fs.readFileSync('assets/runtime/Jelajah-'+key+'.glb')).buffer,'')))
let nodes={},data={},title,active=false
function el(){return {children:[],firstChild:{getContext:()=>({clearRect(){},drawImage(){}})},getContext(){return this.firstChild.getContext()},append(...a){this.children.push(...a)},add(a){this.append(a)},click(){return this.onclick()},setAttribute(){},selectedIndex:0}}
const doc={createElement:el,getElementById:id=>nodes[id]??=el()},ls={removeItem:k=>delete data[k],getItem:k=>data[k],setItem:(k,v)=>data[k]=v}
import {style} from '../src/world/clothes.js'
globalThis.style=style
const src=fs.readFileSync('src/world/profile.js','utf8').replace(/^import .*$/gm,'').replace('export function','function').replace('new T.WebGLRenderer({antialias:true,alpha:true})','({render(){},setSize(){}})')
const profiles=Function('T','clone','document','localStorage','Option','crypto',src+';return profiles')(T,clone,doc,ls,class{},webcrypto)
function open(t,_,label,fn){title=t;nodes={ok:{click:fn}}}
let hero=new T.Group()
const boot=()=>profiles(models,hero,open,()=>active=true,()=>{}, {get:()=>[],set(){}})
const pin=async value=>{doc.getElementById('pin').value=value;await nodes.ok.click()}
let profile=boot();assert(!profile.restore());profile.start(false,null)
assert.equal(nodes.choices.children.length,2)
await pin('123456');assert.equal(title,'Siapa namamu?')
nodes.name.value='Hanafi';nodes.ok.click();assert(active);assert(hero.getObjectByName('Kopiah'));assert.equal(hero.scale.x,1.19);const initial=hero.getObjectByName('Chest').quaternion.clone();hero.animate(.2,0);assert(initial.angleTo(hero.getObjectByName('Chest').quaternion)>.001)
profile.profile();nodes.style.click();nodes.body.children[2].children[0].selectedIndex=1;nodes.body.children[2].children[0].onchange();nodes.ok.click()
assert(!hero.getObjectByName('Tas').visible)
profile.move(8);profile.rename();nodes.name.value='Phi';nodes.ok.click()
active=false;profile=boot();assert(profile.restore());assert.equal(profile.username(),'Phi');assert.equal(profile.home(),8);assert(!hero.getObjectByName('Tas').visible)
profile.start(false,null);assert(active)
globalThis.location={reload(){}}
profile.profile();nodes.logout.click()
active=false;profile=boot();assert(!profile.restore());profile.start(false,null)
await pin('234567');assert(!active);assert(!boot().restore())
nodes.choices.children[1].click();await pin('123456')
assert(active);assert.equal(profile.home(),8);assert(hero.getObjectByName('Jilbab'));hero.animate(.1,5)
profile.profile();assert.equal(title,'Phi');console.log('Profil lokal, PIN, dua avatar, busana, username dan login ulang OK')

profile=boot();assert(profile.restore());assert(hero.getObjectByName('Jilbab'));console.log('Session restore and logout OK')

