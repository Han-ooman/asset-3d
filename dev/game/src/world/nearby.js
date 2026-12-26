import {rig as animateRig,altitude} from './motion.js'
import {sit} from './fishing.js'
import {style} from './clothes.js'
import {duo} from './duo.js'
import * as T from 'three'
import {clone} from 'three/addons/utils/SkeletonUtils.js'
import {bicycle} from './bicycle.js'
export const limit=8
export function closestPlayers(peers,here,now){
 const list=[]
 for(const [id,p] of peers){
  if(now-p.at>4500){peers.delete(id);continue}
  if(here.room!==p.room)continue
  const d=(here.x-p.x)**2+(here.z-p.z)**2+(here.y-p.y)**2
  if(d<=18*18)list.push({id,p,d})
 }
 return list.sort((a,b)=>a.d-b.d).slice(0,limit)
}
// Use only distinct server samples. Smooth remote motion without delaying local input.
export function track(p,old,now){
 const next={...p,at:now,ground:p.y-altitude(p.jump??-1)}
 if(!p.id.startsWith('duo')||!Number.isFinite(p.sample)||!old||old.room!==p.room||old.water!==p.water||old.cycling!==p.cycling)return next
 const gap=p.sample-old.sample
 if(gap<=0)return old
 if(!(gap<1100)||now-old.at>1200||Math.hypot(p.x-old.x,p.z-old.z)>Math.min(12,1+.03*gap))return next
 const from=sample(old,now)
 next.from={x:from.x,y:from.y,z:from.z,rot:from.rot}
 next.duration=Math.min(550,Math.max(90,gap*.8+Math.min(100,p.jitter||0)))
 return next
}
export function sample(p,now){
 if(!p.from||now>=p.at+p.duration)return p
 const u=Math.max(0,(now-p.at)/p.duration),a=p.from,r=p.rot-a.rot
 return {...p,x:a.x+(p.x-a.x)*u,y:a.y+(p.y-a.y)*u,z:a.z+(p.z-a.z)*u,rot:a.rot+Math.atan2(Math.sin(r),Math.cos(r))*u}
}
export function nearby(scene,models,open,resume,tip,getPosition,craft=[],onSeats){
 const id=crypto.randomUUID?.()||Math.random().toString(36).slice(2),peers=new Map(),links=new Set(),slots=[]
 let enabled=false,channel,last=-1000,pending
 const dot=document.createElement('canvas');dot.width=dot.height=64
 const ctx=dot.getContext('2d')
 for(const [radius,color] of [[32,'#073933'],[29,'white'],[21,'#00e77e']]){
  ctx.fillStyle=color;ctx.beginPath();ctx.arc(32,32,radius,0,Math.PI*2);ctx.fill()
 }
 const texture=new T.CanvasTexture(dot);texture.colorSpace=T.SRGBColorSpace
 const marker=new T.SpriteMaterial({map:texture,depthTest:false,depthWrite:false,sizeAttenuation:false})
 function slot(){
  const body=new T.Group(),bike=new T.Group(),tag=new T.Sprite(marker)
  tag.renderOrder=200;scene.add(body,bike,tag)
  const fleet=new T.Group();scene.add(fleet)
  const item={fleet,body,bike,tag,rig:bicycle(bike),avatars:[]}
  slots.push(item);return item
 }
 function receive(p){
  if(!enabled||!p||p.id===id||typeof p.id!=='string'||p.id.length>48)return
  if(![p.x,p.y,p.z,p.rot].every(n=>Number.isFinite(n)&&Math.abs(n)<500)||(!Number.isInteger(p.room)||p.room<0||p.room>999))return
  if(!peers.has(p.id)&&peers.size>=128)return
  peers.set(p.id,track(p,peers.get(p.id),performance.now()))
 }
 function enable(){
  if(enabled)return
  enabled=true
  if(typeof BroadcastChannel!=='undefined'){
   channel=new BroadcastChannel('sambas-presence-1')
   channel.onmessage=e=>receive(e.data)
  }
 }
 function stop(){
  enabled=false;channel?.close();channel=null
  for(const l of links)l.pc.close()
  links.clear();pending=null;peers.clear()
  for(const s of slots)s.fleet.visible=s.tag.visible=s.body.visible=s.bike.visible=false
 }
 function tick(dt,here,span){
  if(!enabled)return
  const now=performance.now()
  if(now-last>=100){
   last=now;const msg={...here,id}
   channel?.postMessage(msg)
   for(const l of links)if(l.dc?.readyState==='open'&&l.dc.bufferedAmount<4096)l.dc.send(JSON.stringify(msg))
   const selected=closestPlayers(peers,here,now),ids=new Set(selected.map(o=>o.id))
   for(const s of slots)if(!ids.has(s.id)){s.id=null;s.fleet.visible=s.tag.visible=s.body.visible=s.bike.visible=false}
   for(const entry of selected){
    let s=slots.find(s=>s.id===entry.id)
    if(!s){s=slots.find(s=>!s.id)||slot();s.id=entry.id;s.body.position.set(entry.p.x,entry.p.y,entry.p.z);s.body.rotation.y=entry.p.rot}
   }
  }
  for(const s of slots){
   const latest=peers.get(s.id),p=latest&&sample(latest,now)
   if(!p||here.room!==p.room){s.fleet.visible=s.tag.visible=s.body.visible=s.bike.visible=false;continue}
   const {body,bike,tag,rig}=s
   const water=p.water===1||p.water===2?p.water:0
   if(water!==s.water){
    s.fleet.clear();s.water=water
    if(water&&craft[water-1]){
     const ship=craft[water-1].clone()
     ship.position.set(0,0,0);ship.rotation.set(0,0,0);ship.visible=true
     s.fleet.add(ship)
    }
    s.old=null
   }
   const i=p.gender===1?1:0
   if(!s.avatars[i]){
    const obj=clone(models[i].scene)
    s.avatars[i]={obj,animate:animateRig(obj,models[i])}
   }
   rig.release()
   const {obj,animate}=s.avatars[i]
   const clothes=Array.isArray(p.look)?p.look.slice(0,4):[0,0,0,0]
   const signature=clothes.join(',')
   if(s.avatars[i].signature!==signature){style(obj,clothes);s.avatars[i].signature=signature}
   if(obj.parent!==body){body.clear();body.add(obj);body.scale.setScalar(1.19)}
   const t=1-Math.exp(-15*dt)
   const base=s.base??=new T.Vector3()
   if(s.old!==s.id||s.room!==p.room||Math.hypot(base.x-p.x,base.z-p.z)>12){s.room=p.room;base.set(p.x,p.y,p.z);s.old=s.id}
   const dx=(p.x-base.x)*t,dz=(p.z-base.z)*t,dist=Math.hypot(dx,dz)
   base.x+=dx;base.y+=(p.y-base.y)*t;base.z+=dz
   body.position.copy(base);body.rotation.y+=Math.atan2(Math.sin(p.rot-body.rotation.y),Math.cos(p.rot-body.rotation.y))*t
   body.visible=!water;tag.visible=true;bike.visible=!water&&!!p.cycling
   s.fleet.visible=!!water
   if(water){
    s.fleet.position.copy(base);s.fleet.rotation.y=body.rotation.y
    tag.position.copy(base);tag.position.y+=3.4;tag.scale.setScalar(span*13/innerWidth);continue
   }
   const jump=p.jump>=0?p.jump+(now-p.at)/1000:-1
   if(jump>=0){base.y=p.ground;body.position.y=p.ground+altitude(jump)}
   animate(dt,p.cycling||p.fishing?0:dist/Math.max(.001,dt),jump)
   if(p.cycling){bike.position.copy(base);bike.rotation.y=body.rotation.y-Math.PI/2;rig.advance(dist);rig.pose(body)}
   if(p.fishing)sit(body,p.fishing,p.reel)
   tag.position.copy(body.position);tag.position.y+=2.42
   const size=span*13/innerWidth;tag.scale.set(size,size,1)
  }
 }
 function panel(){
  open('Pemain sekitar','','Kembali',resume,enabled?'Putuskan koneksi':'Aktifkan',()=>{if(enabled)stop();else enable();panel()})
  const b=document.getElementById('body')
  b.innerHTML='<p>Titik hijau menandai pemain dalam jarak 18 m. Mode ini membagikan posisi dalam game dan pilihan karakter ke tab aktif dan teman yang terhubung.</p>'
  if(!enabled)return
  const note=document.createElement('p'),area=document.createElement('textarea')
  area.rows=3;area.placeholder='Tempel kode teman di sini';area.style.cssText='width:100%;user-select:text;touch-action:auto;font-size:16px'
  note.textContent='Tab lokal aktif. Untuk dua perangkat satu Wi-Fi, A buat undangan, B tempel lalu proses dan kirim balasannya. A tempel balasan lalu proses. Kode berisi informasi koneksi jaringan. Bagikan hanya ke teman tepercaya.'
  b.append(note,area)
  function button(label,fn){const btn=document.createElement('button');btn.textContent=label;btn.onclick=async()=>{btn.disabled=true;try{await fn()}catch(e){note.textContent='Kode tidak sesuai atau koneksi tidak tersedia. Coba lagi.'}finally{btn.disabled=false}};b.append(btn)}
  function connect(){
   if(links.size>=limit)throw Error('Penuh')
   const pc=new RTCPeerConnection({iceServers:[]}),l={pc}
   links.add(l)
   function watch(dc){
    l.dc=dc
    dc.onopen=()=>{if(!enabled)return;note.textContent='Terhubung! Kembali ke peta.';tip('Teman terhubung')}
    dc.onmessage=e=>{try{if(typeof e.data==='string'&&e.data.length<512)receive({...JSON.parse(e.data),id:l.id??=crypto.randomUUID()})}catch{}}
    dc.onclose=()=>{peers.delete(l.id);links.delete(l);pc.close()}
   }
   pc.ondatachannel=e=>watch(e.channel)
   pc.onconnectionstatechange=()=>{if(pc.connectionState==='failed'){note.textContent='Koneksi gagal. Pastikan jaringan mengizinkan koneksi langsung.';pc.close();links.delete(l)}}
   l.watch=watch;return l
  }
  async function output(pc){
   await pc.setLocalDescription()
   if(pc.iceGatheringState!=='complete')await new Promise(resolve=>{pc.onicegatheringstatechange=()=>{if(pc.iceGatheringState==='complete')resolve()};setTimeout(resolve,3500)})
   area.value=btoa(JSON.stringify(pc.localDescription));area.select();note.textContent='Salin kode ini dan kirim ke teman lewat pesan pribadi.'
  }
  button('Buat undangan',async()=>{if(pending){pending.pc.close();links.delete(pending)}pending=connect();pending.watch(pending.pc.createDataChannel('pos',{ordered:false,maxRetransmits:0}));await output(pending.pc)})
  button('Proses kode',async()=>{
   const msg=JSON.parse(atob(area.value.trim()))
   if(msg.type==='answer'&&pending){await pending.pc.setRemoteDescription(msg);pending=null;area.value='';note.textContent='Menghubungkan…'}
   else if(msg.type==='offer'){const l=connect();await l.pc.setRemoteDescription(msg);await output(l.pc)}
   else throw Error()
  })
  button('Salin kode',async()=>{area.select();await navigator.clipboard.writeText(area.value);note.textContent='Kode disalin.'})
 }
 const online=duo(open,resume,getPosition,receive,(ids=[])=>{for(const id of peers.keys())if(id.startsWith('duo-')&&!ids.includes(id))peers.delete(id)},()=>{stop();enabled=true},stop,tip,onSeats)
 return {tick,panel:()=>online.active()?online.panel():panel(),online:online.panel,race:online.race,isOnline:online.active,disconnect:online.close,stop}
}
