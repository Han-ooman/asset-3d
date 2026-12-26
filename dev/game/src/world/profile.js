import {style} from './clothes.js'
import * as T from 'three'
import {clone} from 'three/addons/utils/SkeletonUtils.js'
const $=id=>document.getElementById(id)
const key='sambas.profil.1', genders=['Laki-laki','Perempuan']
async function digest(pin,salt){
 const enc=new TextEncoder()
 const base=await crypto.subtle.importKey('raw',enc.encode(pin),'PBKDF2',false,['deriveBits'])
 const bytes=await crypto.subtle.deriveBits({name:'PBKDF2',salt:enc.encode(salt),iterations:600000,hash:'SHA-256'},base,256)
 return Array.from(new Uint8Array(bytes)).join('-')
}
function rig(obj,model){
 const mixer=new T.AnimationMixer(obj)
 const [idle,walk]=['Idle','Walk'].map(n=>mixer.clipAction(T.AnimationClip.findByName(model.animations,n)).play())
 const bones={}
 for(const n of ['Hips','Chest','Head','ForearmL','ForearmR','UpperArmL','UpperArmR','ShinL','ShinR'])bones[n]=obj.getObjectByName(n)
 let blend=0,t=0,air=0
 const rest=new Map()
 return (dt,speed=0,jump=0)=>{
  for(const [b,q] of rest)b.quaternion.copy(q)
  t+=dt
  blend=T.MathUtils.damp(blend,Math.min(1,speed/3),9,dt)
  air=T.MathUtils.damp(air,Math.min(1,jump*3),14,dt)
  walk.weight=blend*(1-air*.8);idle.weight=1-walk.weight
  walk.timeScale=.77+Math.min(speed,8)*.124
  mixer.update(dt)
  const phase=walk.time*Math.PI*2,a=Math.sin(phase)*blend,breath=Math.sin(t*2.15),still=1-blend
  function pose(n,x,y,z){
   const b=bones[n];if(!b)return
   if(!rest.has(b))rest.set(b,b.quaternion.clone());else rest.get(b).copy(b.quaternion)
   b.rotateX(x);b.rotateY(y);b.rotateZ(z)
  }
  pose('Hips',0,.058*a,.037*a+.021*Math.sin(t*1.4)*still)
  pose('Chest',.028*breath-.083*blend,-.143*a+.04*Math.sin(t*1.5)*still,-.039*a)
  pose('Head',.026*Math.sin(t*1.83),.062*a+.11*Math.sin(t*1.17)*still,.022*Math.cos(t*1.71))
  for(const side of [1,-1]){
   const k=side===1?'L':'R'
   pose('UpperArm'+k,.034*Math.sin(t*1.8+side),0,side*(.032*breath+.39*air))
   pose('Forearm'+k,.096+.13*blend+.12*side*a+.033*breath+.28*air,0,0)
   pose('Shin'+k,-air*(side===1?.44:.72),0,0)
  }
 }
}
export function profiles(models,hero,open,resume,settings,progress){
 const sessionKey='sambas.session.1'
 let accounts=[],user,selected=0
 try{accounts=JSON.parse(localStorage.getItem(key)||'[]')}catch{}
 const store=()=>localStorage.setItem(key,JSON.stringify(accounts))
 const scene=new T.Scene(),cam=new T.OrthographicCamera(-.76,.76,.98,-.98,.01,10)
 const renderer=new T.WebGLRenderer({antialias:true,alpha:true})
 renderer.setSize(280,360,false)
 cam.position.set(0,.98,4);cam.lookAt(0,.88,0)
 const light=new T.DirectionalLight(0xffecd1,1.9);light.position.set(3,4,5)
 scene.add(light,new T.HemisphereLight(0xffffff,0xffdfc0,2.1))
 const previews=models.map(g=>clone(g.scene))
 const idle=previews.map((obj,i)=>rig(obj,models[i]))
 const screens=new Map()
 let clock=0
 function preview(now){
  if(now-clock<33)return
  const dt=Math.min(.08,(now-clock)/1000);clock=now
  for(const [c,i] of screens){
   if(!c.isConnected){screens.delete(c);continue}
   if(!c.offsetWidth)continue
   idle[i](dt);paint(i,c)
  }
 }
 function draw(i,c,look){
 style(previews[i],look);screens.set(c,i);paint(i,c)
 }
 function paint(i,c){
 for(const item of previews)scene.remove(item)
 const obj=previews[i];scene.add(obj);obj.rotation.y=i?.22:-.22
 renderer.render(scene,cam)
 const ctx=c.getContext('2d');ctx.clearRect(0,0,280,360);ctx.drawImage(renderer.domElement,0,0)
 }
 function equip(){
 const g=models[user.gender],obj=g.scene
 hero.clear();hero.add(obj);style(obj,user.look)
 hero.scale.setScalar(1.19)
 hero.animate=rig(obj,g)
 hero.animate(0,0)
 }
 const body=html=>{$('body').innerHTML=html+'<div id=err role=alert></div>'}
 const err=s=>{$('err').textContent=s}
 function cards(){
 const row=$('choices')
 genders.forEach((label,i)=>{
 const btn=document.createElement('button')
 btn.innerHTML='<canvas width=280 height=360></canvas>'+label
 btn.onclick=()=>{selected=i;[...row.children].forEach((b,j)=>b.setAttribute('aria-pressed',String(j===i)))}
 row.append(btn);draw(i,btn.firstChild,[0,0,0])
 })
 row.children[selected].click()
 }
 function login(register=!accounts.length){
 open(register?'Daftar pemain':'Masuk ke Sambas','',register?'Daftar & lanjut':'Masuk',submit,accounts.length?(register?'Sudah punya profil':'Daftar pemain baru'):'',()=>login(!register))
 body((register?'':'<select id=account aria-label="Profil"></select>')+'<div id=choices></div><input id=pin type=password inputmode=numeric autocomplete=off maxlength=6 placeholder="PIN lokal • 6 angka" aria-label="PIN lokal"><div class=note>Profil hanya tersimpan di perangkat ini. Gunakan PIN khusus game.</div>')
 if(!register){
 accounts.forEach((a,i)=>$('account').add(new Option(a.name||'Pemain '+(i+1),i)))
 $('account').onchange=()=>{selected=accounts[$('account').selectedIndex].gender;$('choices').children[selected].click()}
 selected=accounts[0].gender
 }
 cards()
 async function submit(){
 let pin=$('pin').value
 if(!/^\d{6}$/.test(pin))return err('Masukkan enam angka untuk PIN.')
 const choice=selected,existing=register?null:accounts[$('account').selectedIndex]
 $('ok').disabled=$('alt').disabled=true
 try{
 const salt=existing?.salt||crypto.getRandomValues(new Uint32Array(4)).join('-')
 const hash=await digest(pin,salt)
 if(existing&&existing.hash!==hash)return err('PIN tidak cocok dengan profil ini.')
 user=existing||{name:'',salt,hash,look:[0,0,0],stamps:accounts.length?[]:progress.get()}
 if(!existing)accounts.push(user)
 user.outfits??={}
 if(existing)user.outfits[user.gender]=[...user.look]
 user.gender=choice;user.look=[...(user.outfits[choice]||[0,0,0,0])];store();equip();progress.set(user.stamps)
 if(user.name)enter();else rename(true)
 }catch(e){console.error(e);err('Tidak dapat membuka profil. Aktifkan penyimpanan lokal dan gunakan HTTPS atau localhost.')}
 finally{$('ok').disabled=$('alt').disabled=false}
 }
 }
 function rename(first=false){
 open(first?'Siapa namamu?':'Ubah username','','Simpan',()=>{
 const name=$('name').value.trim()
 if(!/^[\p{L}\p{N}_. -]{2,20}$/u.test(name))return err('Gunakan 2–20 huruf, angka, spasi, titik, garis bawah atau tanda hubung.')
 if(accounts.some(a=>a!==user&&a.name.toLowerCase()===name.toLowerCase()))return err('Nama ini sudah digunakan di perangkat ini.')
 user.name=name;store();if(first)enter();else settings()
 },first?'':'Batal',settings)
 body('<input id=name maxlength=20 placeholder="Username" autocomplete=off aria-label="Username">')
 $('name').value=user.name
 }
 function profile(){
 if(!$('hud').hidden)home=null
 open(user.name,'',home?'Menu utama':'Kembali bermain',home||resume,'Pengaturan',settings)
 body('<canvas id=avatar width=280 height=360></canvas><div id=summary></div><button id=style>Busana</button> <button id=ember>Ember</button> <button id=logout>Keluar akun</button>')
 draw(user.gender,$('avatar'),user.look)
 $('summary').textContent=genders[user.gender]+'   ·   '+progress.get().length+' / 4 cap'+(user.home?' · Rumah '+user.home:'')
 $('ember').textContent='Ember · '+(user.ember?.count||0)
 $('ember').onclick=()=>{
  const e=user.ember||{count:0,grams:0,best:0,last:0}
  open('Ember','', 'Kembali ke profil',profile)
  body('<div style="padding:20px;background:#0c4944;color:#fff;border-radius:18px"><strong style="font-size:26px;color:#ffda76">'+e.count+' ikan</strong><p>Total berat · '+(e.grams/1000).toLocaleString('id-ID')+' kg</p><p>Terbesar · '+e.best+' g</p><p>Terakhir · '+e.last+' g</p></div><p>Memancing di kursi dekat bangku Senja. Hasil tersimpan di profil pada perangkat ini.</p>')
 }
 $('style').onclick=wardrobe
 $('logout').onclick=()=>{localStorage.removeItem(sessionKey);location.reload()}
 }
 function wardrobe(){
 let look=[...user.look]
 open('Busana','','Simpan busana',()=>{user.look=[...look];user.outfits??={};user.outfits[user.gender]=[...look];store();style(hero.children[0],look);profile()},'Batal',profile)
 body('<canvas id=avatar width=280 height=360></canvas>')
 const show=()=>draw(user.gender,$('avatar'),look)
 ;[['Baju','Asli','Senja','Mint','Nila'],['Songket','Asli','Emas','Langit','Mawar'],['Tas','Pakai','Lepas'],[user.gender?'Jilbab':'Kopiah','Asli','Emas','Hijau','Ungu']].forEach(([title,...options],i)=>{
 const l=document.createElement('label'),s=document.createElement('select')
 l.textContent=title;options.forEach(n=>s.add(new Option(n)));s.selectedIndex=look[i]||0
 s.onchange=()=>{look[i]=s.selectedIndex;show()};l.append(s);$('body').append(l)
 });show()
 }
 let home=null,wantProfile=false
 function restore(){
  try{
   const id=localStorage.getItem(sessionKey)
   const saved=id&&accounts.find(a=>a.sessionId===id)
   if(!saved?.name||!models[saved.gender]||!Array.isArray(saved.look)||!Array.isArray(saved.stamps))return false
   user=saved;selected=user.gender;equip();progress.set(user.stamps)
   return true
  }catch{user=null;return false}
 }
 function enter(){
  if(!user.sessionId){user.sessionId=crypto.getRandomValues(new Uint32Array(4)).join('-');store()}
  localStorage.setItem(sessionKey,user.sessionId)
  if(wantProfile)profile();else resume()}
 function start(showProfile,menu){
  wantProfile=showProfile;home=menu
  if(user?.name)enter();else login()
 }
 function addFish(grams){
  const prev=user.ember,e=prev||{count:0,grams:0,best:0}
  user.ember={count:e.count+1,grams:e.grams+grams,best:Math.max(e.best,grams),last:grams}
  try{store();return true}catch{user.ember=prev;return false}
 }
 return {addFish,look:()=>user?.look||[0,0,0,0],preview,start,restore,home:()=>user?.home,move:id=>{user.home=id;store()},gender:()=>user?.gender,username:()=>user?.name,profile,rename,save(){user.stamps=progress.get();store()}}
}
