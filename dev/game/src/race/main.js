import {movingWater} from '../systems/river.js'
import {repaint,palette,names} from './colors.js'
import * as T from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
const $=id=>document.getElementById(id),scene=new T.Scene(),cam=new T.OrthographicCamera(-1,1,1,-1,.1,200)
let ticket
try{
 ticket=JSON.parse(sessionStorage.getItem('bidarTicket'))
 sessionStorage.removeItem('bidarTicket')
}catch{}
if(!ticket?.name||!(ticket.expires>Date.now())||window.parent===window){
 $('desc').textContent='Daftar dahulu di meja Bidar di halaman keraton.'
 $('go').disabled=false;$('go').textContent='Kembali ke kota'
 $('go').onclick=()=>window.parent===window?location.replace('./index.html'):window.parent.document.getElementById('back').click()
}else{
const labels=['02  ·  '+ticket.name,'01  ·  Amir','03  ·  Hasan']
const projection=new T.Vector3()
const renderer=new T.WebGLRenderer({canvas:$('c'),antialias:true})
renderer.setPixelRatio(Math.min(devicePixelRatio,1.6))
scene.background=new T.Color(0x438f91)
scene.add(new T.HemisphereLight(0xfffafa,0xc3d7ff,2))
const sun=new T.DirectionalLight(0xffe5b8,2);sun.position.set(-5,10,6);scene.add(sun)
const box=new T.BoxGeometry(),cone=new T.ConeGeometry(.5,1,7),dot=new T.IcosahedronGeometry(.5)
let batches=new Map()
function prop(c,x,y,z,w,h,d,g=box,r=0){
 let k=c+g.uuid
 if(!batches.has(k))batches.set(k,{c,g,ms:[]})
 let o=new T.Object3D();o.position.set(x,y,z);o.scale.set(w,h,d);o.rotation.z=r;o.updateMatrix()
 batches.get(k).ms.push(o.matrix)
}
const surface=new T.Mesh(new T.PlaneGeometry(330,34),new T.MeshLambertMaterial({color:0xffffff}))
surface.rotation.x=-Math.PI/2;surface.position.set(75,-.125,0);scene.add(surface)
const water=movingWater(surface.material)
for(let s of [-1,1]){
 prop(0x8bb956,75,.03,s*43,310,.74,53)
 prop(0xe4c68d,75,.05,s*16.3,300,.42,1.3)
 prop(0xeeddb1,75,.42,s*19,300,.05,2.4)
 for(let x=-40;x<210;x+=5){
 prop(0x674027,x,1.55,s*22,.46,3,.46)
 for(let j=-1;j<=1;j++)prop([0x387548,0x63983b,0x90b843][j+1],x+j,3.3+Math.random()*2,s*22+j,3,3.7,3,dot)
 if(x%10===0){prop(0x704520,x,2,s*17,.09,4,.09);prop(x%20?0xf34430:0xffcc27,x+.74,3.55,s*17,1.5,.84,.07)}
 if(x%15===0){prop(0xffdc87,x,2,s*28,9,4,6);prop(0x743d32,x,5,s*28,15,4,11,cone)}
 }
 for(let x=0;x<=150;x+=5)prop(x%10?0xfff1ce:0xf25734,x,.03,s*2.95,.4,.38,.4,dot)
}
// Rows of spectators behind the river edge. Animate only the cheering arms.
const fans=[],shirts=[0xf3b129,0x127766,0xc54443,0x5867a8,0xffefc7,0x1687a2]
for(const side of [-1,1]){
 for(let i=0;i<182;i++){
  const x=i*.94-8
  if((i%23)>17&&x<141)continue
  for(let row=0;row<(x>140?3:2);row++){
   if(row&&i%3===0)continue
   const z=side*(17.38+row*.92),a=x+row*.31
   const shirt=shirts[(i*7+row*3+(side+1))%shirts.length],skin=i%3?0xd58b55:0xad633c
   const y=.4+row*.16,k=i%6===0?.79:1
   if(row)prop(0x855039,a,.39+row*.08,z,1,row*.16,.92)
   for(const sign of [-1,1])prop(0x21303c,a+.105*sign,y+.26*k,z,.17,.52*k,.21)
   prop(shirt,a,y+.79*k,z,.46,.61*k,.31)
   prop(0x772e39,a,y+.57*k,z,.48,.22*k,.33)
   prop(0xffc954,a,y+.64*k,z,.49,.037,.34)
   prop(skin,a,y+1.31*k,z,.4,.44*k,.36)
   prop(i%3===0?shirt:0x192031,a,y+1.55*k,z,.45,.18,.4)
   if(i%3===0)prop(shirt,a,y+1.26*k,z+side*.16,.48,.46,.19)
   for(const sign of [-1,1])prop(0x192031,a+sign*.091,y+1.34*k,z-side*.187,.038,.048,.025)
   prop(shirt,a-.28,y+.85*k,z,.13,.42,.18,box,-.35)
   fans.push([a+.22,y+1.01*k,z,i+row])
   if(i%11===1&&!row){
    prop(0x714527,a-.35,y+1.45,z,.035,1.9,.035)
    prop(shirt,a+.04,y+2.22,z,.8,.42,.045)
    prop(0xffe9aa,a+.04,y+2.22,z,.22,.22,.052,box,Math.PI/4)
   }
  }
 }
}
const cheering=new T.InstancedMesh(box,new T.MeshLambertMaterial({color:0xd58b55}),fans.length)
cheering.frustumCulled=false;scene.add(cheering)
const arm=new T.Object3D()
function cheer(t){
 fans.forEach(([x,y,z,phase],i)=>{
  const angle=.65+.56*Math.sin(t*5+phase)
  arm.position.set(x+.265*Math.sin(angle),y+.265*Math.cos(angle),z)
  arm.scale.set(.135,.56,.15);arm.rotation.z=-angle;arm.updateMatrix()
  cheering.setMatrixAt(i,arm.matrix)
 })
 cheering.instanceMatrix.needsUpdate=true
}
for(let i=0;i<36;i++)for(let j=0;j<2;j++)prop((i+j)%2?0xfefefe:0x142e35,156.8+j*.58,-.086,(i-17.5)*.6,.58,.03,.6)
for(let {c,g,ms} of batches.values()){
 let o=new T.InstancedMesh(g,new T.MeshLambertMaterial({color:c}),ms.length)
 ms.forEach((m,i)=>o.setMatrixAt(i,m));scene.add(o)
}
let boats=[],state='loading',time=0,prev=0,zoom=1,last=-1
const touch=MOBILE||globalThis.navigator?.maxTouchPoints>0?'Ketuk layar':'Tekan Spasi',instruction=touch+' berulang untuk mendayung. Tim '+names[ticket.color]+' di tengah.'
function menu(mode,title,desc,btn){
 if(mode==='end'&&ticket.online&&window.parent.startBidar)window.parent.startBidar()
 if(mode==='end'&&boats.some(b=>b.finish)){
  const ix=remote?.winner?[side,...[...'abcde'].filter(k=>k!==side)].indexOf(remote.winner):boats.reduce((k,b,i)=>(b.finish||Infinity)<(boats[k].finish||Infinity)?i:k,0)
  state='end';window.parent.champion('Tim '+labels[ix],boats[ix].color);return
 }
 $('go').hidden=false
 state=mode;$('panel').hidden=false;$('hud').hidden=$('tip').hidden=true
 $('title').textContent=title;$('desc').textContent=desc;$('go').textContent=btn;$('go').disabled=false
}
function play(){
 $('panel').hidden=true;$('hud').hidden=$('tip').hidden=false;$('tip').textContent=touch+' berulang'
 $('go').blur();window.focus();prev=performance.now()
}
$('go').onclick=()=>{
 if(state==='pause'){state='run';play();return}
 for(let b of boats)Object.assign(b,{x:0,v:0,age:1,next:0,finish:0})
 time=-3;last=-1;state='start';play();$('pause').disabled=true
}
function pause(){if(ticket.online)return;if(state==='run')menu('pause','Jeda',instruction,'Lanjutkan')}
$('pause').onclick=pause
window.onblur=pause
document.onvisibilitychange=()=>{if(document.hidden)pause()}
function stroke(b){b.v=Math.min(10,b.v+2.45);b.age=0}
function push(){if(state==='run'&&time-last>=.19&&!boats[0].finish){stroke(boats[0]);last=time;if(ticket.online)taps++}}
document.addEventListener('pointerdown',e=>{if(!e.target.closest('button,section'))push()})
if(!MOBILE){
 window.onkeydown=e=>{if(e.code==='Space'&&state==='run'){e.preventDefault();if(!e.repeat)push()}if(e.code==='Escape')pause()}
}
let remote=null,taps=0,closed=false,offset=0,bestRTT=Infinity,side,started=false
async function poll(){
 if(closed)return
 const sent=Date.now()
 try{
  const reply=await window.parent.raceLink({action:remote?'poll':'register',id:remote?.id,taps,name:ticket.name})
  if(closed){window.parent.raceLink({action:'cancel',id:reply.race.id}).catch(()=>{});return}
  const now=Date.now(),rtt=now-sent,estimate=reply.now-(sent+now)/2
  bestRTT=Math.min(bestRTT+5,rtt)
  if(bestRTT===rtt)offset=estimate
  else if(rtt<=bestRTT+90)offset+=Math.max(-20,Math.min(20,(estimate-offset)*.2))
  side=reply.side;remote=reply.race
  if(state==='wait')$('title').textContent='Daftar tunggu Bidar'
  const keys=[side,...[...'abcde'].filter(k=>k!==side)]
  keys.forEach((k,i)=>{
   const row=remote.players[k]
   boats[i].o.visible=!!row
   if(!row)return
   paint(i,row.color??i)
   const number='0'+('abcde'.indexOf(k)+1)
   labels[i]=number+'  ·  '+row.name+(row.bot?' (Bot)':'')
   $('lane'+i).textContent=labels[i]
   const b=boats[i]
   if(row.n!==b.n)b.age=0
   b.n=row.n;b.finish=row.finish;b.target=row.x;b.v=row.v
  })
  if(remote.done||remote.winner){
   const p=boats[0],rank=1+boats.slice(1).filter(b=>b.finish&&b.finish<(p.finish||Infinity)).length
   menu('end',p.finish?(rank===1?'Juara Bidar!':'Finis • Peringkat '+rank):'Waktu habis',labels[0]+(p.finish?' · '+p.finish.toFixed(2)+' detik':' · Belum finis'),'Kembali ke kota')
   $('go').onclick=()=>window.parent.document.getElementById('back').click()
   return
  }
 }catch(e){
  if(closed)return
  if(e.status===409||e.status===410||!window.parent.raceLink){
   menu('end','Lomba tidak tersedia',e.message,'Kembali ke kota')
   $('go').onclick=()=>window.parent.document.getElementById('back').click();return
  }
  $('desc').textContent=$('tip').textContent='Menyambung kembali…'
 }
 if(!closed)setTimeout(poll,remote?(started?Math.max(45,275-(Date.now()-sent)):480):1200)
}
function onlineFrame(dt){
 if(!remote||closed||state==='end'||Object.keys(remote.players).length<5&&Date.now()+offset>=remote.start)return
 time=(Date.now()+offset-remote.start)/1000
 const count=Object.keys(remote.players).length
 if(time<0&&!started){
  window.parent.waitBidar(remote,-time)
  $('desc').textContent=count===1?'Menunggu lawan · '+Math.ceil(-time)+' detik. Jika tidak ada lawan, bot akan ikut.':'Lawan siap. Mulai dalam '+Math.ceil(-time)+' detik.'
  if(time>=-3){$('panel').hidden=true;$('count').textContent=Math.ceil(-time)}
  return
 }
 if(!started){window.parent.startBidar();started=true;state='run';play();$('count').textContent='';$('pause').hidden=true}
 for(const b of boats){
  b.age+=dt;b.x=T.MathUtils.damp(b.x,b.target||0,10,dt)
 }
 const p=boats[0]
 $('rank').textContent='#'+(1+boats.slice(1).filter(b=>b.x>p.x).length)+' / '+boats.length
 $('bar').value=p.x;$('meters').textContent=Math.floor(p.x)+' m';$('speed').textContent=(p.v*3.6).toFixed(1)+' km/j'
 $('tip').textContent=touch+' berulang · '+Math.max(0,Math.ceil(90-time))+' dtk'
}
function frame(now){
 requestAnimationFrame(frame)
 const dt=Math.min(.08,(now-prev)/1000);prev=now
 if(ticket.online)onlineFrame(dt)
 if(state==='wait'||state==='end')return
 if(state==='start'){
 time+=dt;$('count').textContent=Math.ceil(-time)
 if(time>=0){state='run';time=0;$('count').textContent='';$('pause').disabled=false}
 }
 let p=boats[0]
 if(!ticket.online&&state==='run'){
 time+=dt
 boats.forEach((b,i)=>{
 if(b.finish){b.v=0;b.age=1;return};if(i&&time>=b.next){stroke(b);b.next=time+(i===1?.39:.48)+.037*Math.sin(time*2+i)}
 b.age+=dt;b.v*=Math.exp(-dt);b.x+=b.v*dt
 if(!b.finish&&b.x>=150)b.finish=time-(b.x-150)/b.v
 })
 let rank=1+boats.slice(1).filter(b=>p.finish?b.finish&&b.finish<p.finish:b.x>p.x).length
 $('rank').textContent='#'+rank+' / '+boats.length;$('bar').value=p.x;$('meters').textContent=Math.min(150,Math.floor(p.x))+' m';$('speed').textContent=(p.v*3.6).toFixed(1)+' km/j'
 if(p.finish||boats.some(b=>b.finish))menu('end',rank===1?'Juara Bidar!':'Finis • Peringkat '+rank,labels[0]+' · 150 m dalam '+p.finish.toFixed(2)+' detik','Lomba lagi')
 }
 const intro=state==='intro'
 zoom+=((intro? .88:1)-zoom)*.085
 let a=innerWidth/innerHeight,w=Math.max(25,(ticket.online?32:29)*a)*zoom,h=w/a
 cam.left=-w/2;cam.right=w/2;cam.top=h/2;cam.bottom=-h/2;cam.updateProjectionMatrix()
 let x=p.x+(intro?0:2),z=intro?Math.min(h*.22,6):0
 cam.position.set(x-8, intro?15:24,z+25);cam.lookAt(x,0,z);cam.updateMatrixWorld()
 boats.forEach((b,i)=>{
 const el=$('lane'+i)
 projection.set(b.x,1.86,b.o.position.z).project(cam)
 el.hidden=!b.o.visible||Math.abs(projection.x)>1.02||Math.abs(projection.y)>1
 if(el.hidden)return
 el.style.left=Math.max(0,Math.min(innerWidth,innerWidth*(1+projection.x)/2))+'px'
 el.style.top=innerHeight*(1-projection.y)/2+'px'
 })
 for(let b of boats){
 b.o.position.x=b.x;b.o.position.y=.035*Math.sin(now*.003+b.o.position.z)
 let angle=Math.sin(Math.min(1,b.age/.31)*Math.PI*2)*.43
 b.crew.forEach(m=>m.rotation.z=-angle)
 b.foam.forEach((m,i)=>{let f=(i%12+now*.009)%12;m.visible=b.v>.6;m.position.set(b.x-4-f*.55,-.06,b.o.position.z+(i<12?1:-1)*(.38+f*.14));m.scale.set(.9,.11,.19)})
 }
 cheer(now*.001);water.value=now*.001
 boats.forEach((b,i)=>water.wake.value[i].set(b.x,b.o.position.z,0,Math.min(1,b.v/8)))
 renderer.render(scene,cam)
}
function paint(i,color){
 repaint(boats[i],color,T)
 const el=$('lane'+i);el.style.background='#'+palette[color].toString(16).padStart(6,'0');el.style.color=color===0?'#172e31':'white'
}
window.onresize=()=>renderer.setSize(innerWidth,innerHeight,false);window.onresize()
new GLTFLoader().load('./bidar.glb',({scene:model})=>{
 for(let i=0;i<(ticket.online?5:3);i++){
 if(i>=3){const tag=$('lane2').cloneNode(false);tag.id='lane'+i;$('lane2').after(tag)}
 $('lane'+i).textContent=labels[i]||''
 let o=model.clone(),crew=[],foam=[]
 o.position.z=[0,-5.9,5.9,-11.8,11.8][i]
 
 o.traverse(m=>{
 if(!m.isMesh)return
 if(m.name.startsWith('Atlet'))crew.push(m)
 })
 const mat=new T.MeshBasicMaterial({color:0xc6f5e4})
 for(let j=0;j<24;j++){let m=new T.Mesh(dot,mat);scene.add(m);foam.push(m)}
 scene.add(o);boats.push({o,crew,foam,x:0,v:0,age:1})
 }
 const order=[ticket.color,...palette.map((_,i)=>i).filter(i=>i!==ticket.color)]
 boats.forEach((b,i)=>{paint(i,order[i]);b.o.visible=!ticket.online})
 if(ticket.online){
  remote=ticket.registration.race;side=ticket.registration.side;offset=ticket.registration.now-Date.now()
  window.parent.cancelBidar=()=>{closed=true;if(remote)window.parent.raceLink({action:'cancel',id:remote.id}).catch(()=>{})}
  menu('wait','Mendaftar…',instruction,'Menunggu');$('go').hidden=true
  $('lane1').textContent='Menunggu';$('lane2').textContent='03 · Hasan (Bot)'
  poll()
 }else menu('intro','Lomba Sampan Bidar',instruction,'Mulai lomba')
 requestAnimationFrame(frame)
},undefined,()=>{window.parent.startBidar?.();$('desc').textContent='Model bidar gagal dimuat. Buka ulang lomba.'})

}
