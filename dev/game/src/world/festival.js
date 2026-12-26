import * as T from 'three'
import {palette,names} from '../race/colors.js'
export function festival({visibility,scene,land,box,person,renderer,markers,hero,halo,walkers,batches,actors}){
 const $=id=>document.getElementById(id),ui=document.createElement('div')
 ui.id='festival';ui.hidden=true;document.body.append(ui)
 ui.innerHTML=`<div class="mast"><small>KERATON SAMBAS　◆　150 M</small><h2>Sampan Bidar</h2></div>
 <div class="dock"><div class="roster"></div><div class="options"></div><div class="noteLine" role="status"></div><button id="drop">Kembali</button> <button id="joinBidar">Daftar tim</button></div>`
 const find=s=>ui.querySelector(s),options=find('.options'),roster=find('.roster'),note=find('.noteLine')
 const camera=new T.PerspectiveCamera(44,1,.05,260),stage=new T.Group()
 scene.add(stage);stage.visible=false
 const crews=[],gold=0xffcc42
 for(let j=0;j<5;j++){
  const team=new T.Group();stage.add(team);team.position.set((j-2)*4,0,4)
  const crew=[]
  team.visible=false
  for(let i=0;i<8;i++){
   const p=person(team,gold);p.position.set((i%4-1.5)*.89,.1,-Math.floor(i/4)*1.2);crew.push(p)
  }
  crews.push({team,crew})
 }
 const cup=new T.Group();stage.add(cup)
 const metal=new T.MeshStandardMaterial({color:gold,roughness:.24,metalness:.32})
 function ring(top,bottom,h,y){
  const m=new T.Mesh(new T.CylinderGeometry(top,bottom,h,16),metal);cup.add(m);m.position.y=y
 }
 ring(.28,.36,.17,0);ring(.11,.18,.38,.23);ring(.44,.14,.53,.63);ring(.47,.47,.07,.9)
 for(const s of [-1,1]){
  const h=new T.Mesh(new T.TorusGeometry(.21,.044,6,16),metal);h.position.set(s*.39,.68,0);cup.add(h)
 }
 const podium=new T.Group();stage.add(podium)
 box(podium,0,-4,.46,8,4,.8,0x104b43)
 box(podium,0,-4,.88,8.1,4.1,.11,gold)
 box(podium,0,-6.02,.45,.14,.05,.49,gold)
 const confetti=new T.InstancedMesh(new T.BoxGeometry(.065,.16,.024),metal,130)
 podium.add(confetti)
 let lastRoster=''
 const chip=names.map((n,i)=>{
  const b=document.createElement('button');b.textContent=n;b.style.setProperty('--paint','#'+palette[i].toString(16).padStart(6,'0'))
  b.onclick=()=>{choice=i;paint()};options.append(b);return b
 })
 let choice=0,taken=[],mode='',clock=0,serial=0,timer,saved=[],remote,exit,launch,name,locked=false
 function paint(){
  if(!locked&&taken.includes(choice))choice=palette.findIndex((_,i)=>!taken.includes(i))
  chip.forEach((b,i)=>{b.disabled=taken.includes(i)||locked;b.setAttribute('aria-pressed',String(i===choice));b.title=taken.includes(i)?'Warna sudah dipilih':names[i]})
  $('joinBidar').disabled=locked||choice<0
 }
 function lineup(slots){
  roster.replaceChildren()
  roster.style.gridTemplateColumns=remote?'repeat(5,minmax(0,1fr))':''
  crews.forEach(({team,crew},i)=>{
   if(!remote&&mode!=='win'&&i>=3){team.visible=false;return}
   const p=slots[i];team.visible=!!p
   const el=document.createElement('span');el.textContent='0'+(i+1)+'  ·  '+(p?.name||'Menunggu…')
   if(p){el.style.borderColor='#'+palette[p.color].toString(16).padStart(6,'0');crew.forEach(o=>o.shirt.forEach(m=>m.material.color.setHex(palette[p.color])))}
   roster.append(el)
  })
 }
 function start(){
  visibility.restoreExterior()
  saved=[hero,halo,...walkers,...actors.map(p=>p.p),...markers.map(e=>e[0]),...land.children.filter(o=>/^Tiang|^Gerbang_istana/.test(o.name))].map(o=>[o,o.visible])
  for(const [o] of saved)o.visible=false
  for(const [o] of batches)if(!/^Tiang|^Gerbang_istana/.test(o.name))o.visible=true
  stage.position.x=-9;stage.visible=true;ui.hidden=false;clock=0
  for(const {team} of crews)team.position.y=0;for(const {crew} of crews)crew.forEach(p=>{p.walk(0);p.children[1].rotation.z=p.children[3].rotation.z=0})
  podium.visible=cup.visible=false
 }
 function stop(){
  serial++;clearTimeout(timer);mode='';stage.visible=false;ui.hidden=true
  for(const [o,v] of saved)o.visible=v
  saved=[]
 }
 function show(r){
  const list=r?[...'abcde'].map(k=>r.players[k]):[]
  const key=JSON.stringify(list.map(p=>p?[p.name,p.color]:null))
  if(key===lastRoster)return
  lastRoster=key
  lineup(list);taken=list.filter(Boolean).map(p=>p.color);paint()
 }
 async function refresh(id){
  if(id!==serial||locked||!remote)return
  try{
   const reply=await remote({action:'inspect'})
   if(id!==serial||locked)return
   show(reply.race)
   note.textContent=reply.race?'Pilih warna yang masih tersedia':'Pilih warna tim · Bot mengisi tempat kosong setelah 15 detik'
  }catch{if(id===serial)note.textContent='Memeriksa kembali koneksi…'}
  if(id===serial&&!locked)timer=setTimeout(()=>refresh(id),950)
 }
 function open(player,api,go,cancel){
  start();lastRoster='';mode='select';name=player;remote=api;launch=go;exit=cancel;locked=false;choice=0
  ui.className='';find('h2').textContent='Sampan Bidar';options.hidden=false;$('joinBidar').hidden=false
  $('drop').hidden=false;$('drop').textContent='Kembali';note.textContent=api?'Memeriksa tim…':'Pilih warna tim · Dua tim bot akan ikut berlomba'
  show(null);refresh(++serial)
 }
 $('drop').onclick=()=>{if(locked&&mode!=='wait')return;if(mode==='wait'){document.getElementById('back').click();return}stop();exit()}
 $('joinBidar').onclick=async()=>{
  if(locked)return
  const id=++serial;locked=true;paint();note.textContent='Mendaftarkan tim…'
  try{
   const reply=remote?await remote({action:'register',name,color:choice}):null
   if(id!==serial)return
   if(reply){mode='wait';show(reply.race);options.hidden=true;$('joinBidar').hidden=true;$('drop').hidden=false;$('drop').textContent='Batalkan';note.textContent='Menyiapkan lomba…'}
   else stop()
   launch(choice,reply)
  }catch(e){locked=false;paint();note.textContent=e.message;timer=setTimeout(()=>refresh(id),1300)}
 }
 function victory(title,color){
  stop();start();mode='win';ui.className='winner';find('h2').textContent='Juara Bidar'
  options.hidden=$('joinBidar').hidden=true;$('drop').hidden=false;$('drop').textContent='Kembali ke kota';locked=false
  lineup([null,null,{name:title,color}]);note.textContent=title+'  ·  Tim '+names[color]
  cup.visible=podium.visible=true
 }
 function frame(dt){
  clock+=dt
  const win=mode==='win',u=Math.min(clock/4,1),aspect=innerWidth/innerHeight
  camera.aspect=aspect;camera.fov=win?45:49;camera.updateProjectionMatrix()
  const d=win?Math.max(8,7/aspect):Math.max(13,23/aspect)
  camera.position.set(-9+(win?Math.sin((u-.5)*1.2)*d:0),win?4.6-u:5+d*.13,4+d*(win?Math.cos((u-.5)*1.2)+.24*(1-u):1))
  camera.lookAt(-9,win?2.42:1.1,4);camera.updateMatrixWorld()
  for(const {crew,team} of crews)if(team.visible)crew.forEach((p,i)=>{
   p.position.y=(win?1:.11)+(win?.12:.03)*Math.abs(Math.sin(clock*(win?5:2)+i))
   if(win){
    const lift=Math.min(1,clock/1.5)
    p.children[1].rotation.x=-2.95*lift;p.children[3].rotation.x=-2.95*lift
    if(i===1||i===2)p.children[i===1?3:1].rotation.z=(i===1?-1:1)*.42*lift
   }
  })
  if(win){
   cup.position.set(0,1.91+.78*Math.min(1,clock/1.5)+.05*Math.sin(clock*5),4.32)
   const o=new T.Object3D()
   for(let i=0;i<130;i++){o.position.set(5*Math.sin(i*39),8-(clock*2.4+i*.32)%8,4+Math.sin(i)*3);o.rotation.set(i+clock*4,i,clock*3);o.updateMatrix();confetti.setMatrixAt(i,o.matrix)}
   confetti.instanceMatrix.needsUpdate=true
  }
  renderer.render(scene,camera)
 }
 return {open,stop,frame,get active(){return !!mode},victory,wait:(r,t)=>{show(r);note.textContent=(Object.keys(r.players).length<2?'Menunggu lawan · ':'Mulai dalam ')+Math.ceil(t)+' dtk'}}
}
