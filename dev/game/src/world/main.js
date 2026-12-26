import {duration,altitude} from './motion.js'
import {angling} from './fishing.js'
import {finish,joinery} from './finish.js'
import {festival as setupFestival} from './festival.js'
import {streets,emblem,hall} from './detail.js'
import {sunset} from './sunset.js'
import {makeHouse} from './house.js'
import {nearby} from './nearby.js'
let multiplayer
import {bicycle} from './bicycle.js'
import {profiles} from './profile.js'
import {compass,solar,gates,sx,sy,reference} from '../systems/compass.js'
import {balaiX,balaiY,garden,mosqueFloor,palaceBlocked,junction} from '../systems/physics.js'
import {movingWater,schools} from '../systems/river.js'
import {Visibility,obstacle} from '../systems/visibility.js'
const visibility=new Visibility()
import * as THREE from 'three'
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js'
const $=id=>document.getElementById(id),pi=Math.PI,T=2*pi,H=Math.hypot,clamp=(a,b,c)=>Math.max(b,Math.min(a,c))
let renderer
try{renderer=new THREE.WebGLRenderer({canvas:$('c'),antialias:true,powerPreference:'high-performance'})}catch(e){$('splash').hidden=true;$('ok').textContent='WebGL 2 tidak tersedia';$('body').textContent='Aktifkan akselerasi grafis di browser, lalu buka ulang game.';throw e}
let scene=new THREE.Scene(),cam=new THREE.OrthographicCamera(-1,1,1,-1,.1,1200),zoom=1,boat,ready=false
scene.background=new THREE.Color(0xc0e8e6)
scene.add(new THREE.HemisphereLight(0xfff9e8,0xb9c8df,1.89))
const sun=new THREE.DirectionalLight(0xffecc8,2.12);sun.position.set(-55,90,28);scene.add(sun,sun.target)
renderer.shadowMap.enabled=true
renderer.shadowMap.type=THREE.PCFSoftShadowMap
sun.castShadow=true
sun.shadow.camera.up.set(1,0,0);sun.shadow.mapSize.setScalar(innerWidth<680?1024:2048)
Object.assign(sun.shadow.camera,{left:-65,right:65,bottom:-65,top:65,near:1,far:310})
sun.shadow.camera.updateProjectionMatrix()
sun.shadow.bias=-.00026;sun.shadow.normalBias=.042
const dial=$('dial').getContext('2d')
$('bearing').onclick=()=>{yaw=reference-pi/4;tip('Arah peta sesuai referensi')}
let lastGate=0
function closestGate(){
 return gates.reduce((i,g,j)=>dist(g[3],g[4])<dist(gates[i][3],gates[i][4])?j:i,0)
}

const north=[[-108,-28],[-90,-33],[-70,-36],[-52,-35],[-10,-35],[9,-34],[52,-25],[67,-19],[89,-5],[108,4]],south=[[-108,-75],[-72,-80],[-41,-82],[-18,-87],[4,-91],[22,-86],[40,-71],[55,-59],[72,-51],[90,-44],[108,-38]]
function bank(P,a){let j=1;while(j<P.length-1&&a>P[j][0])j++;let [b,c]=P[j-1],[e,f]=P[j];return c+(a-b)*(f-c)/(e-b)}
const canal=[[-108,82],[-75,80],[-39,73],[-16,75],[16,70],[54,64],[82,68],[108,63]],bridges=[-88,-55,48,86]
const land=new THREE.Group(),palace=new THREE.Group(),mosque=new THREE.Group(),homes=[0,1,2].map(makeHouse),houses=[];let house=homes[0],rooms=[land,palace,mosque,house.root],walls=[],batches=[]
scene.add(...rooms,...homes.slice(1).map(h=>h.root));homes.forEach(h=>h.root.visible=false);let address=null,returnPoint=null
const pos=(g,x,y,z=0)=>g.position.set(x,z,-y)
function box(g,x,y,z,w,d,h,c,geo){let m=new THREE.Mesh(geo||new THREE.BoxGeometry(w,h,d),new THREE.MeshLambertMaterial({color:c,flatShading:true}));pos(m,x,y,z);g.add(m);return m}
function group(g){let u=new THREE.Group;g.add(u);return u}
const brown=0x693528,cream=0xffedbc,gold=0xffc448,green=0x14655d,ink=0x192237
function person(parent,c){
 let g=group(parent),limbs=[]
 for(let j of [-1,1]){
 let leg=group(g);pos(leg,.14*j,0,.76);box(leg,0,0,-.29,.28,.3,.58,ink);box(leg,0,-.05,-.61,.3,.42,.17,brown);limbs.push(leg)
 let arm=group(g);pos(arm,.357*j,0,1.43);box(arm,0,0,-.24,.23,.37,.53,c);box(arm,0,0,-.58,.2,.29,.2,0xeaaa6d);limbs.push(arm)}
 const cyl=(z,top,base,h,color)=>box(g,0,0,z,0,0,0,color,new THREE.CylinderGeometry(top,base,h,8))
 g.shirt=[cyl(1.17,.326,.37,.78,c),limbs[1].children[0],limbs[3].children[0]]
 g.cloth=group(g)
 g.wrap=box(g.cloth,0,0,.85,0,0,0,0x962234,new THREE.CylinderGeometry(.39,.416,.37,8))
 for(let z of [.704,1.01])box(g.cloth,0,0,z,0,0,0,gold,new THREE.CylinderGeometry(.42,.42,.042,8))
 g.pattern=[0,1,2].map(i=>{let p=group(g.cloth);for(let k=0;k<8;k++){
 let t=k*pi/4;let m=box(p,.4*Math.sin(t),.4*Math.cos(t),.855,0,0,0,gold,i===0?new THREE.ConeGeometry(.079,.181,4):i===1?new THREE.OctahedronGeometry(.081):new THREE.IcosahedronGeometry(.064));m.rotation.y=t}
 p.visible=i==0;return p})
 box(g,0,0,1.88,0,0,0,0xf1b779,new THREE.DodecahedronGeometry(.342))
 cyl(2.066,.285,.339,.143,ink)
 g.hat=cyl(2.25,.311,.338,.278,ink);g.band=cyl(2.18,.343,.346,.056,gold);g.band.visible=false
 for(let j of [-1,1])box(g,j*.128,-.304,1.91,.061,.035,.076,ink)
 g.scale.setScalar(.745)
 g.walk=phase=>limbs.forEach((m,i)=>m.rotation.x=[1,-1,-1,1][i]*phase)
 return g
}
const hero=group(scene);let account
let halo=box(scene,0,0,0,0,0,0,0xffdf49,new THREE.RingGeometry(.86,1.02,28))
halo.rotation.x=-pi/2;halo.material=new THREE.MeshBasicMaterial({color:0xffe052,side:THREE.DoubleSide})
const markers=[],people=[]
const desk={a:-5,b:17,name:'Daftar Bidar'}
let seeking=false
const stall=group(land);pos(stall,desk.a,desk.b,.1)
for(let i of [-1,1])for(let j of [-1,1])box(stall,1.65*i,j,1.37,.11,.11,2.75,gold)
for(let i=-4;i<=4;i++)box(stall,i*.45,0,2.86,.45,2.58,.28,i%2?green:cream)
box(stall,0,-.68,.5,3.28,.7,1,green)
box(stall,0,-.68,1,3.46,.85,.08,gold)
box(stall,.55,-.68,1.06,.56,.41,.03,cream)
let clerk=person(stall,0xef8731);pos(clerk,0,.18);clerk.rotation.y=.22
walls.push([desk.a,desk.b,1.7,1.1])

function pin(parent,a,b,label,color='#0a4947',z=3.6){
 let canvas=document.createElement('canvas');canvas.width=512;canvas.height=112;let c=canvas.getContext('2d');c.font='bold 43px sans-serif';let width=Math.ceil(c.measureText(label).width+54);canvas.width=width;c.font='bold 43px sans-serif';c.fillStyle=color;c.beginPath();c.roundRect(0,0,width,86,32);c.fill();c.beginPath();c.moveTo(width/2-19,80);c.lineTo(width/2,108);c.lineTo(width/2+19,80);c.fill();c.fillStyle='#fff9dd';c.textAlign='center';c.fillText(label,width/2,58)
 let tex=new THREE.CanvasTexture(canvas);tex.colorSpace=THREE.SRGBColorSpace
 let m=new THREE.Sprite(new THREE.SpriteMaterial({map:tex,depthTest:false,depthWrite:false}));m.renderOrder=20;pos(m,a,b,z);parent.add(m);markers.push([m,width/112]);return m}
function npc(r,a,b,name,c,txt){
 let p=person(rooms[r],c);pos(p,a,b,r?0.08:.14);p.rotation.y=-.55;let tag=pin(rooms[r],a,b,name,'#8d4425');people.push({r,a,b,name,txt,p,tag,x0:a,y0:b,t:0})}
const fish=angling(land,pin,walls,g=>account.addFish(g))
const dusk=sunset(scene,land,box,group,pin,walls,fish)
pin(land,desk.a,desk.b,'Daftar Bidar','#9b461d',4.15)
npc(0,-12,-8,'Ayu',0xe86d31,'Selamat datang di Sambas! Ayo kumpulkan empat cap perjalanan. Mampir ke keraton dan masjid, lalu cari Pak Udin di seberang sungai. Sepeda tersedia di alun-alun.')
npc(0,-15,-23.8,'Pak Nakhoda',green,'Turunlah ke ujung dermaga di balik gerbang kuning. Naik sampan, lalu ikuti tanda emas ke titian seberang. Daftar lomba di halaman keraton.')
npc(0,-33,bank(south,-33)-1.8,'Pak Udin',0x85409b,'Selamat sampai di kampung seberang! Ini cap penyeberanganmu. Sampanmu menunggu di ujung titian untuk perjalanan pulang.')
npc(1,2,-2,'Pak Hasan',green,'Selamat datang di ruang istana. Perhatikan warna kuning pada dinding dan ukiran di atas pintu. Dari sini kamu bisa kembali ke alun-alun lewat pintu keluar.')
npc(2,2,-1,'Bang Amir',0x917231,'Selamat datang di Masjid Jami’. Coba lihat lampu gantung di tengah ruangan dan pagar galeri yang melengkung. Terima kasih sudah menjaga ketenangan.')
const doors=[[-9,20,'Keraton'],...gates.map(([x,y,name])=>[x,y,'Masjid · '+name])]
doors.forEach(([a,b,t])=>pin(land,a,b,t,'#214978',2.7))
const docks=[[-9,-37,-9,-42],...[-96,-69,-33,12,48,83].map(a=>[a,bank(south,a)+5,a,bank(south,a)+10])]
for(let [a,b] of docks)pin(land,a,b,'Titian','#166879',2.6)
pin(palace,0,-10,'Keluar','#214978',2.2)
// Four framed openings replace the original continuous wall in the prayer hall.
function expandHall(interior){
 for(const part of [...interior.children])if(/^(Dinding|Pintu)/.test(part.name))interior.remove(part)
 interior.scale.set(sx,1,sy)
 const panel=(x,y,z,w,d,h,col)=>box(mosque,x,y,z,w,d,h,col)
 for(const [axis,fixed,width,center] of [[0,10,14,0],[0,-10,14,-5],[1,-14,10,-6.1],[1,14,10,0]]){
  const side=group(mosque)
  function piece(u,z,w,h,d,col,inset=0){
   let o=box(side,axis?fixed-Math.sign(fixed)*inset:u,axis?u:fixed-Math.sign(fixed)*inset,z,axis?d:w,axis?w:d,h,col)
   return o
  }
  for(const [lo,hi] of [[-width,center-1.6],[center+1.6,width]]){
   let l=hi-lo
   if(axis&&fixed<0||!axis&&fixed<0){
    piece((lo+hi)/2,.2,l,.4,.25,brown);continue
   }
   piece((lo+hi)/2,4.4,l,8.8,.28,0x8e4427)
   for(let i=0;i<Math.floor(l/3.4);i++){
    let u=lo+(i+.5)*l/Math.floor(l/3.4)
    for(let z of [2.1,6.5]){
     piece(u,z,2.56,2.95,.18,ink,.19);piece(u,z,2.22,2.59,.08,0x94c4c9,.32)
     piece(u,z,.13,2.64,.12,brown,.41);piece(u,z,2.3,.12,.12,brown,.41)
    }
   }
   for(let z of [.24,4.35,8.65])piece((lo+hi)/2,z,l,.28,.4,brown)
  }
  for(let sign of [-1,1]){
   piece(center+sign*1.57,1.92,.28,3.84,.48,brown)
   piece(center+sign*1.57,3.36,.34,.18,.56,gold)
   piece(center+sign*1.27,1.7,.34,3.35,.62,0xae5325,.21)
  }
  piece(center,3.83,3.8,.36,.61,brown)
  piece(center,3.6,3.23,.12,.49,gold)
  if(fixed>0)piece(center,6.38,3.24,4.85,.26,0x843b20)
  visibility.add(side,2)
 }
 for(const [i,[,,label,x,y]] of gates.entries()){
  panel(x,y,.095,i%2?2.8:1.65,i%2?1.65:2.8,.05,green)
  pin(mosque,x,y,'↗ '+label,'#21566c',2.65)
 }
 // Add slim gold edge stripes along the wider carpet.
 for(let i of [-1,1])panel(i*13.71,0,.081,.075,19.45,.016,gold)
}
const furniture=[]
function furnish(x,y,z,w,d,h,c,block=false){
 let o=box(palace,x,y,z,w,d,h,c)
 if(block)furniture.push(o)
 return o
}
const teak=0x854226,wallColor=0xfac54a
furnish(0,5,-.2,28,32,.43,brown)
for(let i=0;i<28;i++)furnish(i-13.5,5,.04,.984,32,.07,i%2?0xa8542c:0xbf723c)
function rug(x,y,w,d,c){
 furnish(x,y,.09,w,d,.03,c)
 for(let j of [-1,1]){
 furnish(x+j*(w/2-.17),y,.11,.06,d-.18,.02,gold)
 furnish(x,y+j*(d/2-.15),.11,w-.2,.06,.02,gold)
 }}
rug(0,-4,17,10,0x932644);rug(0,11,3.85,19.7,green)
function wall(x,y,w,d){
 furnish(x,y,2.37,w,d,4.62,wallColor,true)
 for(let z of [.34,4.53])furnish(x,y,z,w+.08,d+.08,.27,teak,true)
}
wall(0,21,28,.26)
for(let side of [-1,1]){
 wall(side*14,5,.23,32)
 for(let y of [3,9,15])wall(side*8.35,y,11.3,.23)
 for(let y of [6,12,18]){
  let x=side*2.75
  for(let j of [-1,1]){
   wall(x,y+j*2.12,.22,1.78)
   furnish(x,y+j*1.21,1.8,.39,.22,3.57,teak,true)
  }
  furnish(x,y,3.91,.3,2.6,1.47,teak,true)
  for(let j of [-1,1])furnish(x+side*1.04,y+j*1.15,1.68,2.14,.13,3.2,0x883522,true)
  rug(6*side,y,4,4.5,side<0?0x22566b:0xa83326)
  furnish(side*10.55,y,.47,4.7,2.8,.84,teak)
  furnish(side*10.55,y,.97,4.48,2.77,.28,cream)
  furnish(side*9.71,y,1.13,2.87,2.78,.08,green)
  furnish(side*12.1,y,1.2,.85,1.7,.21,0xffffff)
 }
 for(let y of [-8,-4,0,6,12,18]){
  furnish(side*13.8,y,2.45,.16,2.8,2.6,0x50847f,true)
  for(let j of [-1,0,1])furnish(side*13.68,y+j*1.35,2.45,.17,.1,2.73,teak,true)
 }
 furnish(side*10,-4,.49,2.72,6.6,.85,teak)
 furnish(side*11.08,-4,1.31,.52,6.6,1.59,green)
 for(let j of [-1,0,1])furnish(side*9.8,-4+j*2.04,1.03,1.95,1.94,.28,green)
 furnish(side*6,-4,.46,2.79,2.18,.8,teak)
 furnish(side*6,-4,.91,2.96,2.38,.13,gold)
 furnish(side*6,-4,1.27,.43,.43,.65,green)
}
let px=-9,py=-12,room=0,ride='jalan',active=false,keys={},finger=null,yaw=reference-pi/4,time=0,last=0,step=0,dirty=true,task,action,notice=0,stamps=[],showed=false
try{stamps=JSON.parse(localStorage.sambasStamps||'[]')}catch{}
let coins=25,fast=0,hour=8,weather=0,day=1
const phase=()=>hour<5||hour>=19?3:hour<11?0:hour<16?1:2
const conditions=['Cerah','Berawan','Hujan'],periods=['Pagi','Siang','Sore','Malam']
function sky(){return weather?weather-1:[0,1,0,2,1,0,2,0][(Math.floor(hour/3)+day-1)%8]}
function settings(){
 open('Pengaturan','Satu hari berlangsung 8 menit selama kamu bermain. Pilih waktu untuk langsung melihat perubahan.','Kembali')
 let b=$('body');const edit=document.createElement('button');edit.textContent='Ubah username';edit.onclick=()=>account.rename()
 const connect=document.createElement('button');connect.textContent='Pemain sekitar';connect.onclick=()=>multiplayer.panel()
 const duoBtn=document.createElement('button');duoBtn.textContent='Main bersama · Online';duoBtn.onclick=()=>multiplayer.online();const audioBtn=document.createElement('button')
 const audioLabel=()=>audioBtn.textContent=sound?'Suara · aktif':'Suara · mati'
 audioLabel();audioBtn.onclick=()=>{sound=!sound;audioStart();audioLabel()}
 b.append(audioBtn,document.createElement('br'),duoBtn,document.createElement('br'),connect);b.prepend(edit,document.createElement('br'));for(let [name,opt,idx,fn] of [['Waktu',periods,phase(),v=>hour=[7,12,17,21][v]],['Cuaca',['Otomatis',...conditions],weather,v=>weather=v]]){
 let l=document.createElement('label'),s=document.createElement('select');l.textContent=name;opt.forEach(a=>s.add(new Option(a)));s.selectedIndex=idx;s.onchange=()=>{fn(s.selectedIndex);dirty=true};l.append(s);b.append(l)}
}
$('wear').onclick=()=>account.profile();$('config').onclick=settings;$('clock').onclick=settings
const hemi=scene.children[0],lamps=[]
for(let a of [-12.35,-5.65])for(let b of [8.6,19,24,-25]){
 let bulb=box(land,a,b,3.82,0,0,0,0xffb641,new THREE.CylinderGeometry(.45,.29,.7,6))
 let q=box(land,a,b,.18,0,0,0,gold,new THREE.CircleGeometry(2.9,32))
 q.rotation.x=-pi/2;q.material=new THREE.MeshBasicMaterial({color:0xffc44e,transparent:true,depthWrite:false,opacity:.19})
 lamps.push([bulb,q])
}
const rainArray=new Float32Array(540*6),rainGeo=new THREE.BufferGeometry()
rainGeo.setAttribute('position',new THREE.BufferAttribute(rainArray,3))
let shower=new THREE.LineSegments(rainGeo,new THREE.LineBasicMaterial({color:0xd0efff,transparent:true,opacity:.66}));land.add(shower);shower.frustumCulled=false
let routes=[]
for(let j=0;j<4;j++){
 let o=group(land);for(let i of [-1,1])box(o,0,i*.34,0,.19,.79,.105,ink).rotation.x=i*.38;routes.push(o)
}
const market=[[-26,-11,'Mak Ani','Bubur pedas',8],[-26,-16,'Bang Ali','Jeruk sambal',5],[-26,-21,'Kak Siti','Kue lapis',4]]
for(let [a,b,n,food,price] of market){
 walls.push([a-1.6,b,1.18,1.7]);npc(0,a,b,n,0x9b366a,'');let p=people.at(-1);p.sale={food,price};p.shop=group(land);pos(p.shop,a-1.6,b,.11)
 box(p.shop,0,0,.5,1.55,2.5,.96,brown);box(p.shop,0,0,1,1.77,2.7,.14,cream)
 for(let j of [-1,1])box(p.shop,0,j,1.85,.11,.11,2,brown)
 for(let k=0;k<7;k++){box(p.shop,0,k*.43-1.29,2.85,2.45,.43,.26,k%2?cream:green);box(p.shop,0,k*.31-.93,1.22,.45,.24,.28,k%2?gold:0xed5825)}
}
function trade(p){
 say(p,p.sale.food+' seharga '+p.sale.price+' koin. Tambah kecepatan selama 45 detik. Saldo '+coins+' koin.',p.sale)
}
const walkers=[]
for(let j=0;j<42;j++){
 let g=group(land),c=[0x3584b7,0xe69627,0xba4561,0x15a57d,0xffeed4,0x5768ae][j%6]
 for(let s of [-1,1])box(g,.14*s,0,.35,.16,.22,.7,ink)
 box(g,0,0,1.05,0,0,0,c,new THREE.CylinderGeometry(.24,.29,.73,7))
 box(g,0,0,1.59,0,0,0,0xe8a570,new THREE.DodecahedronGeometry(.243,0))
 box(g,0,0,1.75,0,0,0,j%3?ink:cream,new THREE.CylinderGeometry(.238,.24,.19,8))
 walkers.push(g)
}
const trails=[[-30,-24,-17,-23],[-19,-17,6,-17],[-8,5,-8,20],[-20,6,-17,-4],[-2,-10,-2,6],[-20,-7,-20,4],[-14,-21,-8,-31],[10,16,40,16],[-25,-31,-11,-31],[0,-31,11,-30]]
function life(dt){
 hour+=dt/(dusk.active?90:20);if(hour>=24){hour-=24;day++;coins+=15;tip('Hari baru • +15 koin')}
 let stage=phase(),w=sky(),night=stage===3,light=clamp((7.6-Math.abs(hour-12))/2,0,1),warm=clamp(1-Math.abs(Math.abs(hour-12)-5.8)/2,0,1)
 $('clock').textContent=String(Math.floor(hour)).padStart(2,'0')+':'+String(Math.floor(hour%1*60)).padStart(2,'0')+' · '+conditions[w]
 $('money').textContent='◈ '+coins+(fast>time?'  ↑ '+Math.ceil(fast-time)+'s':'')
 hemi.intensity=room?1.7:1.1+light*.84;hemi.color.setHex(0x93a9ff).lerp(new THREE.Color(0xfffbef),light)
 const cycle=solar(hour)
 sun.intensity=cycle.above?cycle.fade*(w===2?.83:w===1?1.45:2.35):.13
 sun.color.setHex(cycle.above?0xfff3de:0x90afff).lerp(new THREE.Color(0xff9745),warm*.85)
 if(birds){birds.volume=room||night?0:w?0.32:0.65;music.volume=room?0.26:0.48}
 const tx=Math.round(px/2)*2,tz=-Math.round(py/2)*2
 sun.target.position.set(tx,0,tz)
 sun.position.set(tx+cycle.x*125,Math.max(4,125*cycle.y),tz+125*cycle.z)
 sun.castShadow=cycle.above
 scene.background.setHex(0x142742).lerp(new THREE.Color(w?0x9db5c2:0xb6e7ee),light).lerp(new THREE.Color(0xfdb079),warm*.72)
 lamps.forEach(([o,q])=>{o.material.emissive.setHex(night?0xffb642:0);o.visible=q.visible=night})
 shower.visible=w===2&&!room
 if(shower.visible){
 for(let i=0;i<540;i++){let k=i*6,t=24-(i*3.17+time*22)%24;rainArray[k]=px+(i*13.97%48)-24+.18*t;rainArray[k+1]=t;rainArray[k+2]=-py+(i*5.381%48)-24;rainArray[k+3]=rainArray[k]-.19;rainArray[k+4]=t-1;rainArray[k+5]=rainArray[k+2]}
 rainGeo.attributes.position.needsUpdate=true}
 routes.forEach((g,i)=>{g.visible=!night&&w!=2;pos(g,40*Math.sin(time*.15+i*.23)-10,24*Math.cos(time*.17)+i*2,17+Math.sin(time+i)+18*THREE.MathUtils.smoothstep(40*Math.sin(time*.15+i*.23)-10,-5,11));g.children.forEach((wing,k)=>wing.rotation.x=(k?1:-1)*Math.sin(time*7+i)*.63)})
 walkers.forEach((g,j)=>{
 let [a,b,u,v]=trails[j%trails.length],f=.5+.49*Math.sin(time*(.12+.02*(j%4))+j*2.34),waiting=stage===1&&j%6===0
 if(waiting){a=u=-25+j%5;b=v=-13-j%4}
 g.visible=j<(night?8:w===2?15:stage===0?34:42)
 pos(g,a+(u-a)*f+(j%3)*.39,b+(v-b)*f,.11+(waiting?0:.049*Math.abs(Math.sin(5*time+j))))
 if(!room&&!aquatic()&&g.visible){
 const dx=g.position.x-px,dz=g.position.z+py,r=ride==='jalan'?.75:.96,len=H(dx,dz)
 if(len<r){g.position.x=px+r*(len?dx/len:1);g.position.z=-py+r*(len?dz/len:0)}
 }
 g.rotation.y=Math.atan2(u-a,b-v);g.children[0].rotation.x=waiting?0:.42*Math.sin(time*6+j);g.children[1].rotation.x=-g.children[0].rotation.x
 })
 people.forEach((p,j)=>{
 if(p.sale){p.closed=hour<6||hour>=19;p.p.visible=p.shop.visible=!p.closed;p.tag.visible=!p.closed&&chat?.p!==p;return}
 p.tag.visible=chat?.p!==p;let l=p.r?1.3:2.05,dist0=dist(p.a,p.b),walk=night||dist0<3.6?0:1
 if(walk){p.t+=dt*.53;p.a=THREE.MathUtils.damp(p.a,p.x0+l*Math.sin(p.t+j*.5),4,dt);p.b=THREE.MathUtils.damp(p.b,p.y0+.47*Math.cos(p.t+j*.5),4,dt)}
 pos(p.p,p.a,p.b,p.r?.15:.13);pos(p.tag,p.a,p.b,2.89);p.p.walk(walk*.39*Math.sin(time*5+j));p.p.rotation.y=walk?Math.atan2(l*Math.cos(p.t+j*.5),.47*Math.sin(p.t+j*.5)):Math.atan2(px-p.a,p.b-py)
 })
}
const cycle=group(land),speedboat=group(land)
for(let j of [-1,1]){
 box(speedboat,0,j*1.18,.76,6.45,.26,.73,cream)
 box(speedboat,0,j*1.32,.67,6.5,.06,.22,0x118dbe)
 box(speedboat,-1,j*.56,1.1,1,.78,.65,ink)
}
const pedals=bicycle(cycle)
box(speedboat,0,0,.39,6.4,2.42,.67,0x126a9b);box(speedboat,1.83,0,1,2.58,2.4,.5,cream);box(speedboat,.72,0,1.52,.17,2.22,.69,0x30607d);box(speedboat,-3.52,0,.57,.82,.96,1.35,ink)

// Cockpit, windshield, helm, rub rails and outboard.
for(const side of [-1,1]){
 box(speedboat,1.02,side*.97,1.25,.09,.09,.87,ink)
 box(speedboat,-1.35,side*.55,1.05,.17,.87,.64,0x184960).rotation.z=.17
 box(speedboat,-.4,side*1.18,1.17,4.93,.12,.085,0x94512b)
}
const shield=box(speedboat,1.05,0,1.4,.068,1.91,.65,0x91d8dc)
shield.rotation.z=.26;shield.material.transparent=true;shield.material.opacity=.56;shield.material.depthWrite=false
box(speedboat,-3.54,0,.99,.62,.55,.37,0x213044)
box(speedboat,-3.54,0,1.03,.64,.57,.09,0xec5b3d)
box(speedboat,.52,-.46,1.24,0,0,0,ink,new THREE.TorusGeometry(.215,.038,6,16)).rotation.y=1.2
const vehicles=[['sepeda',cycle,-9,-18,10],['sampan',null,-9,-42,13],['perahu motor',speedboat,-9,-42,25]].map(([name,obj,a,b,speed],i)=>({name,obj,a,b,speed,water:i>=1,x0:a,y0:b,tag:pin(land,a,b,['Sepeda','Sampan','Perahu motor'][i],'#115452',2.8)}))
function current(){return vehicles.find(v=>ride===v.name)}
function aquatic(){return !!current()?.water}
function dockAt(v,d){v.a=d[2];v.b=d[3];v.obj.rotation.y=0}
function boats(d){
 function board(v){dockAt(v,d);ride=v.name;px=v.a;py=v.b;resume();tip('Dekati titian untuk merapat')}
 open('Pilih angkutan sungai','Kedua perahu bisa dipanggil dari titian mana pun. Ketuk Batal untuk kembali berjalan.','Sampan',()=>board(vehicles[1]),'Perahu motor',()=>board(vehicles[2]))
 let cancel=document.createElement('button');cancel.textContent='Kembali';cancel.onclick=resume;$('body').append(document.createElement('br'),cancel)
}
function park(v){v.a=px;v.b=py;ride='jalan';let X=px,Y=py
 for(let i=0;i<8;i++){let a=X+2.7*Math.cos(i*pi/4),b=Y+2.7*Math.sin(i*pi/4);if(walkable(a,b)){px=a;py=b;break}}
 tip('Kendaraan diparkir')}
function drive(a,b,elev){
 for(let v of vehicles){
 let riding=v.name===ride,X=riding?px:v.a,Y=riding?py:v.b
 
 if(!riding&&v.water){
  const main=Y>bank(north,X)-16,P=main?north:south
  X+=v===vehicles[2]?5.6:-5.6
  X=clamp(X,-102,102)
  Y=bank(P,X)+(main?-3.6:3.6)
  v.obj.rotation.y=Math.atan2(bank(P,X+2)-bank(P,X-2),4)
 }
 pos(v.obj,X,Y,v.water?-.94+.048*Math.sin(time*2.8+X*.23)+.024*Math.cos(time*4+Y*.48):riding?elev:.15)
 if(v.water){
  const load=riding?Math.min(1,H(vx,vz)/v.speed):0
  v.obj.rotation.x=.019*Math.sin(time*2.2+X*.26)
  v.obj.rotation.z=.014*Math.sin(time*3.4+Y*.31)+.035*load
 }
 pos(v.tag,X,Y,2.74);v.tag.visible=!riding
 }
}

function dist(a,b){return H(px-a,py-b)}
function closest(){return docks.reduce((p,q)=>dist(p[0],p[1])<dist(q[0],q[1])?p:q)}
let floorY=0,jumpY=0,jumpTime=-1,vx=0,vz=0,smoothYaw=reference-pi/4,followX=null,followY=0
const waters=[]
const swim=schools(land,bank,north,south)
function stopMotion(){jumpTime=-1;floorY=jumpY=vx=vz=0;followX=null;chat=null}
function jump(){if(active&&!dusk.active&&!festival?.active&&!(room===2&&px< -10.5)&&ride==='jalan'&&jumpTime<0)jumpTime=0}
$('jump').onclick=jump
function onDeck(a,b){
 if(Math.abs(a+9)<1.86&&b>=-37.85&&b<=-30.5)return true
 return docks.slice(1).some(([x])=>Math.abs(a-x)<.83&&b>=bank(south,x)-2.25&&b<=bank(south,x)+5.8)
}
function walkable(a,b){
 if(floorY<.55&&jumpY<1.75){
 const hit=(x,y,r)=>H(a-x,b-y)<r&&H(a-x,b-y)<H(px-x,py-y)
 if(people.some(p=>p.r===room&&!p.closed&&hit(p.a,p.b,.79)))return false
 if(!room&&walkers.some(g=>g.visible&&hit(g.position.x,-g.position.z,ride==='jalan'?.71:.92)))return false
 }
 if(room===3)return house.valid(a,b)
 if(room===1)return !palaceBlocked(a,b)
 if(room===2){
  if(jumpY>0&&a< -10.5&&b> -3.55)return false
  if(mosqueFloor(a/sx,b/sy,floorY)<0||b< -7.65&&Math.abs(a)<3.95)return false
  return ![[0,5.5],[5,4],[7,0],[7,-6],[-6,0],[-7,5.5]].some(([u,v])=>H(u*sx-a,v*sy-b)<.72)
 }
 if(Math.abs(a)>106||b>113||b< -109||junction(a,b))return false
 if(b<bank(north,a)+.42&&b>bank(south,a)-.42)return ride==='jalan'&&onDeck(a,b)
 const r=ride==='jalan'?.32:.55
 if(garden(a,b,r,jumpY))return false
 let q=b-bank(canal,a)
 if(q>-.3&&q<6.3&&!bridges.some(u=>Math.abs(a-u)<2.37-r))return false
 return !walls.some(([u,v,w,d])=>Math.abs(a-u)<w+r-.3&&Math.abs(b-v)<d+r-.3)}
function wet(a,b){
 return a>=-103&&a<=103&&b<=bank(north,a)-4.2&&(b>=bank(south,a)+5||junction(a,b,3.5))
}
function navigate(a,b){
 let valid=aquatic()?wet:walkable
 if(valid(a,py))px=a
 if(valid(px,b))py=b
 if(room===2){const next=mosqueFloor(px/sx,py/sy,floorY);if(next>=0)floorY=next}
}
function updateMotion(dt,u,v){
 const oldX=px,oldY=py
 const len=H(u,v),speed=current()?.speed??(time<fast?3.6:2.65)
 const fac=len?speed/len:0
 let steps=Math.max(1,Math.ceil(dt*144)),h=dt/steps
 for(let j=0;j<steps;j++){
  const k=aquatic()?(len?3.6:2.35):ride==='sepeda'?(len?7:5):jumpY>0?(len?3.1:.65):19
  vx=THREE.MathUtils.damp(vx,u*fac,k,h);vz=THREE.MathUtils.damp(vz,v*fac,k,h)
  if(jumpTime>=0){
   jumpTime+=h
   if(jumpTime>=duration)jumpTime=-1
   jumpY=altitude(jumpTime)
  }
  const x0=px,y0=py
  navigate(px+vx*h,py+vz*h)
  if(px===x0)vx=0
  if(py===y0)vz=0
 }
 if(H(vx,vz)>.1){
  step+=dt*H(vx,vz)*1.95
  const turn=(obj,angle)=>obj.rotation.y+=Math.atan2(Math.sin(angle-obj.rotation.y),Math.cos(angle-obj.rotation.y))*(1-Math.exp(-16*dt))
  turn(hero,Math.atan2(vx,-vz))
  if(current())turn(current().obj,Math.atan2(vz,vx))
 }
 if(ride==="sepeda")pedals.advance(H(px-oldX,py-oldY))
 pedals.release()
 hero.animate?.(dt,ride==='jalan'&&dt?H(px-oldX,py-oldY)/dt:0,jumpTime)
}
function release(){vx=vz=0;keys={};finger=null;$('stick').hidden=true}
const launch=performance.now()
function mainMenu(){
 followX=null;active=false;release();$('hud').hidden=$('shade').hidden=true;$('mainMenu').hidden=false;dirty=true
}
let wantOnline=false,music,birds,sound=true
function audioStart(){
 if(typeof Audio==='undefined')return
 if(!music){
  music=new Audio('./musik.mp3');birds=new Audio('./burung.mp3')
  music.loop=birds.loop=true;music.volume=.48;birds.volume=.62
  document.addEventListener('visibilitychange',()=>{if(document.hidden){music.pause();birds.pause()}else audioStart()})
 }
 for(const a of [music,birds])if(sound)a.play().catch(()=>{});else a.pause()
}
function startPage(profile,online=false){
 audioStart();wantOnline=online
 if(!online&&!profile)multiplayer?.disconnect?.()

 $('mainMenu').hidden=true;account.start(profile,mainMenu)
}
$('play').onclick=()=>startPage(false)
$('multi').onclick=()=>startPage(false,true)
$('mainProfile').onclick=()=>startPage(true)
$('toMenu').onclick=mainMenu
$('quit').onclick=()=>{
 $('mainMenu').hidden=true
 open('Keluar dari game?','Profil tetap tersimpan di perangkat ini.','Keluar',()=>{
 if(MOBILE&&window.GameExit)window.GameExit.postMessage('exit')
 else {sessionStorage.setItem('sambas.menuOnce','1');location.reload()}
 },'Batal',mainMenu)
}
function open(title,desc,btn='Lanjutkan',fn=resume,extra='',other=null){
 $('toMenu').hidden=!['Jeda','Daftar pemain','Masuk ke Sambas','Pengaturan'].includes(title);$('cancelBoat').hidden=title!=='Pilih angkutan sungai';$('cancelBoat').onclick=resume;active=false;release();$('hud').hidden=true;$('shade').hidden=false;$('heading').textContent=title;$('body').textContent=desc;$('ok').disabled=false;$('ok').textContent=btn;$('ok').onclick=fn;$('alt').hidden=!extra;$('alt').textContent=extra;$('alt').onclick=other;$('map').hidden=true;dirty=true}
function resume(){followX=null;if(!account?.username()){mainMenu();return}active=true;dirty=true;$('hud').hidden=false;$('shade').hidden=true;last=performance.now();context()}
function tip(t){$('tip').textContent=t;notice=time+3}
function visit(h){
 house=homes[(h.id-1)%3];rooms[3]=house.root;address=h;returnPoint=[px,py];room=3;px=0;py=-4.65;stopMotion();release()
 rooms.forEach((o,i)=>o.visible=i===3);yaw=0;zoom=1;resume()
}
function homeMenu(h){
 const mine=account.home()===h.id
 open(['Rumah Zamrud','Rumah Delima','Rumah Nilam'][(h.id-1)%3]+' · '+h.id,mine?'Ini tempat tinggalmu. Dekati tempat tidur untuk beristirahat.':'Masuk sebagai tamu atau jadikan rumah ini tempat tinggal profilmu.','Masuk',()=>visit(h),mine?'Batal':'Jadikan rumahku',mine?resume:()=>{account.move(h.id);visit(h)})
 if(!mine){const c=document.createElement('button');c.textContent='Batal';c.onclick=resume;$('body').append(document.createElement('br'),c)}
}
function leaveHouse(){
 room=0;[px,py]=returnPoint;returnPoint=null;address=null;stopMotion()
 rooms.forEach((o,i)=>o.visible=i===0);yaw=reference-pi/4;resume()
}
function enter(i){
 stopMotion();notice=0
 if(!i){if(room===2)lastGate=closestGate()+1;[px,py]=doors[lastGate];room=0}
 else{lastGate=i-1;room=i===1?1:2;if(room===1){px=0;py=-8}else{[px,py]=gates[i-2].slice(3);tip('Dekati salah satu dari empat pintu untuk keluar')}}
 release();rooms.forEach((o,k)=>o.visible=k===room);yaw=room?0:reference-pi/4;zoom=1;context()
}
let chat=null
function say(p,text,deal=null){
 chat={p,until:time+14,deal}
 $('speech').textContent=text
 $('speaker').textContent=p.name
 $('buy').hidden=!deal
 if(deal)$('buy').textContent='Beli · '+deal.price+' koin'
}
function closeChat(){chat=null;$('chat').hidden=true}
$('dismiss').onclick=closeChat
$('buy').onclick=()=>{
 if(!chat?.deal)return
 const {p,deal}=chat
 if(p.closed||dist(p.a,p.b)>5)return closeChat()
 if(coins<deal.price)return say(p,'Koinmu belum cukup. Coba lagi besok, ya.')
 coins-=deal.price;fast=time+45;say(p,'Terima kasih! Langkahmu lebih cepat selama 45 detik.')
}
function placeChat(){
 if(!chat||chat.p.closed||chat.p.r!==room||time>chat.until||dist(chat.p.a,chat.p.b)>5||floorY>2)return closeChat()
 let {p}=chat;p.tag.visible=false
 let v=new THREE.Vector3(p.a,2.48,-p.b).project(cam)
 let el=$('chat');el.hidden=false
 let x=(1+v.x)*innerWidth/2,y=(1-v.y)*innerHeight/2
 const w=el.offsetWidth/2,left=clamp(x,w+6,innerWidth-w-6)
 el.style.left=left+'px';el.style.top=Math.max(el.offsetHeight+6,y-8)+'px'
 el.style.setProperty('--pointer',clamp(x-left+w,14,2*w-14)+'px')
}
function speak(p){
 let response=p.txt
 if(p.name!=='Pak Nakhoda'&&!stamps.includes(p.name)){
 stamps.push(p.name);try{account.save()}catch{}
 response+=stamps.length===4?' Lengkap! Keempat cap sudah kamu dapatkan.':' +1 cap perjalanan.'}
 say(p,response)
}
function objective(){
 if(room===3)return {a:0,b:-5.5,name:'Pintu keluar'}
 if(room){
 if(floorY>1)return {a:-8.8*sx,b:6*sy,name:'Tangga turun'}
 const gate=gates[closestGate()]
 return people.find(p=>p.r===room&&!stamps.includes(p.name))||(room===2?{a:gate[3],b:gate[4],name:'Keluar · '+gate[2]}:{a:0,b:-6,name:'Keluar'})}
 let across=py<=bank(south,px)+7
 if(aquatic()){let d=stamps.includes('Pak Udin')?docks[0]:docks[3];return {a:d[2],b:d[3],name:'Merapat ke titian'}}
 if(across)return !stamps.includes('Pak Udin')?people[2]:{a:closest()[0],b:closest()[1],name:'Kembali ke titian'}
 if(seeking)return desk
 if(!stamps.includes('Ayu'))return people[0]
 for(let i of [1,2])if(!stamps.includes(people[i+2].name))return {a:doors[i-1][0],b:doors[i-1][1],name:doors[i-1][2]}
 if(!stamps.includes('Pak Udin'))return ride!='jalan'?{a:-9,b:-32,name:'Parkir di gerbang'}:{a:-9,b:-37,name:'Naik sampan'}
 return null}
function context(){
 $('jump').hidden=ride!=='jalan'
 let p=people.filter(o=>floorY<1&&!o.closed&&o.r===room&&dist(o.a,o.b)<3.5).sort((a,b)=>dist(a.a,a.b)-dist(b.a,b.b))[0],i=doors.findIndex(([a,b])=>dist(a,b)<4),dock=closest(),d=dist(dock[2],dock[3])
 const home=!room&&ride==='jalan'?houses.filter(h=>Math.max(Math.abs(px-h.a),Math.abs(py-h.b))<h.r+2.1).sort((h,k)=>dist(h.a,h.b)-dist(k.a,k.b))[0]:null
 let label='Peta kawasan';action=atlas
 let v=current(),near=vehicles.filter(o=>!o.water&&dist(o.a,o.b)<3.35).sort((a,b)=>dist(a.a,a.b)-dist(b.a,b.b))[0]
 const seat=dusk.near(px,py)
 const spot=fish.near(px,py)
 if(!room&&!v&&!chat&&spot!==undefined){
  label=fish.occupied(spot)?'Kursi terisi':'Memancing'
  action=()=>{if(fish.occupied(spot)){tip('Pilih kursi kosong di sebelahnya');return}
   release();closeChat();fish.start(spot);dusk.start(spot)}
 }
 else if(!room&&!v&&!chat&&seat!==undefined){label='Duduk · Senja';action=()=>{release();closeChat();dusk.start(seat,()=>{hour=17.25})}}
 else if(v&&!v.water){label='Turun '+ride;action=()=>park(v)}
 else if(v){if(d<10){label='Merapat';action=()=>{[px,py]=dock;dockAt(v,dock);ride='jalan';tip('Perahu ditambatkan')}}else{label='Cari titian';action=()=>tip('Dekati titian untuk turun')}}
 else if(chat){label='Tutup dialog';action=closeChat}
 else if(!room&&dist(desk.a,desk.b)<3.85){label='Daftar Bidar';action=registerRace}
 else if(p&&(!near||room||dist(p.a,p.b)<dist(near.a,near.b))){label=(p.sale?'Belanja · ':'Bicara · ')+p.name;action=()=>p.sale?trade(p):speak(p)}
 else if(home){label=account.home()===home.id?'Rumahku':'Rumah '+home.id;action=()=>homeMenu(home)}
 else if(room===3){
 if(dist(-5.62*house.sign,4)<3.45&&py>1.65){label='Tidur';action=()=>open('Istirahat','Tidur sampai pukul 07.00?','Tidur',()=>{if(hour>=7)day++;hour=7;resume();tip('Selamat pagi!')},'Batal',resume)}
 else if(dist(4.55*house.sign,1.48)<3.05){label='Makan';action=()=>{fast=time+25;tip('Sudah makan · Langkah lebih cepat 25 detik')}}
 else{label='Keluar rumah';action=leaveHouse}
 }
 else if(room===2){
 const g=gates[closestGate()]
 if(floorY<.2&&dist(g[3],g[4])<2.9){label='Keluar · '+g[2];action=()=>enter(0)}
 else{label='Cari pintu';action=()=>tip(floorY>1?'Turun lewat tangga dahulu':'Ikuti tanda keluar ke salah satu pintu')}
 }
 else if(room){label='Keluar';action=()=>enter(0)}
 else if(i>=0){label='Masuk · '+doors[i][2];action=()=>enter(i+1)}
 else if(near){label='Naik '+near.name;action=()=>{ride=near.name;px=near.a;py=near.b}}
 else if(dist(dock[0],dock[1])<4.5){label='Pilih perahu';action=()=>boats(dock)}
 $('act').textContent=label;$('home').hidden=room!==1||!p
 task=objective();$('goal').textContent=stamps.length+'/4 cap   •   '+(task?task.name+'  '+Math.round(dist(task.a,task.b))+' m':'Jelajah bebas')
 $('place').innerHTML='<b>'+['Sambas', 'Keraton','Masjid Jami’','Rumah '+address?.id][room]+'</b>'+(ride==='jalan'?'Jalan kaki':ride.toUpperCase())
}
function atlas(){
 open('Kawasan Keraton','Garis putih membatasi kawasan istana, alun-alun, dan Masjid Jami’. Biru menandai posisimu, kuning tujuanmu. Jarum merah menunjuk utara.','Kembali',resume,'Kembali ke alun-alun',spawn)
 let m=$('map');m.hidden=false;m.width=740;m.height=530
 const c=m.getContext('2d'),t=reference,C=Math.cos(t),S=Math.sin(t)
 function project(a,b){return [365+1.75*(C*a-S*b),265-1.75*(S*a+C*b)]}
 function path(P,col,size=0){c.beginPath();for(let p of P)c.lineTo(...project(...p));if(size){c.lineWidth=size;c.strokeStyle=col;c.stroke()}else{c.fillStyle=col;c.fill()}}
 c.fillStyle='#e4ebcd';c.fillRect(0,0,740,530)
 path([[-108,-111],[108,-111],[108,115],[-108,115]],'#90b871')
 path([...north,...south.slice().reverse()],'#4599ae')
 path([[22,-86],[34,-111],[52,-111],[40,-71]],'#4599ae')
 path(canal,'#4599ae',10)
 for(let route of [[[-108,56],[108,56]],[[-108,97],[108,97]],[[-55,10],[11,10]],[[10,16],[108,16]],[[55,16],[55,42]],...bridges.map(a=>[[a,a==48?16:bank(north,a)+5],[a,115]])])path(route,'#f9dc9e',5)
 path([[-39,-33],[8,-33],[49,-24],[49,13],[13,18],[13,52],[-39,52],[-39,-33]],'white',5)
 function dot(a,b,l,color,dx=10,dy=6){let [x,y]=project(a,b);c.fillStyle=color;c.beginPath();c.arc(x,y,7,0,T);c.fill();c.font='bold 19px system-ui';c.lineWidth=4;c.strokeStyle='#fff8e8';c.strokeText(l,x+dx,y+dy);c.fillStyle='#143731';c.fillText(l,x+dx,y+dy)}
 for(let [a,b] of docks)dot(a,b,'','#fff9db')
 dot(-5,17,'Bidar','#b94422',12,24);dot(-9,34,'Keraton','#8e4921');dot(29,-4,'Masjid Jami’','#8e4921',-125,4);dot(-33,-91,'Pak Udin','#8e4921')
 for(let d of gates)dot(...d.slice(0,2),'','#155056')
 if(task&&!room)dot(task.a,task.b,'','#ffcf22')
 for(const h of houses)if(account?.home?.()===h.id)dot(h.a,h.b,'Rumahku','#086458')
 dot(...(room===3?returnPoint:room?doors[lastGate].slice(0,2):[px,py]),'','#1146bd')
 c.save();c.translate(574,10);c.scale(.83,.83);compass(c,t,hour);c.restore()
}
function spawn(){stopMotion();room=0;rooms.forEach((o,i)=>o.visible=!i);ride='jalan';notice=0;px=-9;py=-12;vehicles.forEach(v=>{v.a=v.x0;v.b=v.y0});yaw=reference-pi/4;zoom=1;resume()}
function pause(){open('Jeda',MOBILE?'Seret untuk berjalan. Ketuk tombol aksi di dekat objek. Gunakan Lompat, ↻ dan Peta untuk menjelajah.':'WASD atau panah untuk bergerak. E untuk berinteraksi. Spasi untuk lompat. Q untuk memutar kamera. M untuk peta. Di layar sentuh, seret di area permainan.','Lanjutkan',resume,'Kembali ke alun-alun',spawn)}
function atDesk(){return !room&&ride==='jalan'&&dist(desk.a,desk.b)<3.85}
function registerRace(){
 if(!atDesk()){seeking=!seeking;tip(seeking?'Ikuti panah ke meja Bidar di halaman keraton':'Petunjuk Bidar dimatikan');context();return}
 active=false;release();closeChat();$('hud').hidden=true
 festival.open(account.username(),multiplayer.isOnline()?multiplayer.race:null,race,resume)
}
let festival
function race(color,registration){
 if(!atDesk()||!account.username())return
 window.raceLink=multiplayer?.race
 window.waitBidar=(r,t)=>festival.wait(r,t)
 window.startBidar=()=>{festival.stop();$('race').style.opacity='1';$('race').style.visibility='visible';$('back').hidden=false;$('race').focus()}
 window.champion=(title,color)=>{
  $('race').hidden=$('back').hidden=true
  festival.victory(title,color)
  $('race').src='about:blank';window.cancelBidar=null
 }
 sessionStorage.setItem('bidarTicket',JSON.stringify({color,registration,online:!!registration,name:account.username(),expires:Date.now()+60000}))
 seeking=false;release();active=false;$('shade').hidden=$('hud').hidden=true;$('race').hidden=false
 $('back').hidden=!!registration;$('race').style.visibility='visible';$('race').style.opacity=registration?'0':'1'
 $('race').src='./race.html';$('race').focus()
}
$('back').onclick=()=>{festival.stop();window.cancelBidar?.();window.cancelBidar=null;$('race').src='about:blank';$('race').hidden=$('back').hidden=true;resume()}
$('stop').onclick=pause;$('atlas').onclick=atlas;$('challenge').onclick=registerRace;$('home').onclick=()=>enter(0)
function interact(){if(festival?.active)return;if(dusk.active){dusk.end();return}if(active){if(jumpTime>=0)return;context();let old=ride;action();if(old!=ride){vx=vz=0;closeChat()}if(active)context()}}
$('act').onclick=interact
$('turn').onclick=()=>yaw+=pi/2
function scale(f){zoom=clamp(zoom*f,.52,1.9)}
$('plus').onclick=()=>scale(1.25);$('minus').onclick=()=>scale(.8)
let canvas=$('c')
canvas.onwheel=e=>scale(e.deltaY<0?1.15:.87)
canvas.onpointerdown=e=>{if(!active||dusk.active||festival?.active)return;canvas.setPointerCapture(e.pointerId);finger=[e.clientX,e.clientY,0,0];$('stick').hidden=false;$('stick').style.left=e.clientX-45+'px';$('stick').style.top=e.clientY-45+'px';$('nub').style.transform='none'}
canvas.onpointermove=e=>{if(!finger)return;let x=e.clientX-finger[0],y=e.clientY-finger[1],l=Math.max(1,H(x,y)/34);finger[2]=x/l;finger[3]=y/l;$('nub').style.transform='translate('+x/l+'px,'+y/l+'px)'}
canvas.onpointerup=canvas.onpointercancel=release
if(!MOBILE){window.onkeydown=e=>{let k=e.key.toLowerCase();if(festival?.active||!account||!$('mainMenu').hidden||!$('splash').hidden||e.target.matches?.('input,select,textarea')||e.repeat)return;if(dusk.active){if(fish.fishing&&k===' '){e.preventDefault();fish.pull();return}if(k==='escape'||k==='e')dusk.end();return}if(k==='escape'&&active&&chat){closeChat();return}if(k==='escape'&&ready&&$('race').hidden){if(active)pause();else if($('heading').textContent==='Pilih angkutan sungai')resume();else $('ok').click();return}if(!active)return
 if(k===' '){e.preventDefault();jump();return}keys[k]=true;if(k=='b')account.profile();if(k=='t')settings();if(k=='e')interact();if(k=='q')$('turn').click();if(k=='m')atlas()}
window.onkeyup=e=>keys[e.key.toLowerCase()]=false};onblur=release;onresize=()=>dirty=true
function tick(dt){
 time+=dt;life(dt)
 if(!room)swim(time)
 let u=0,v=0;if(!MOBILE){u=+(keys.d||keys.arrowright||0)-(keys.a||keys.arrowleft||0);v=+(keys.s||keys.arrowdown||0)-(keys.w||keys.arrowup||0)}
 if(finger&&H(finger[2],finger[3])>6){u=finger[2];v=finger[3]}
 smoothYaw=THREE.MathUtils.damp(smoothYaw,yaw,12,dt);let theta=pi/4+smoothYaw,co=Math.cos(theta),si=Math.sin(theta),a=u*co-v*si,b=-u*si-v*co
 if(!dusk.active)updateMotion(dt,a,b)
 for(const t of waters){t.value=time;t.day.value=clamp((7.6-Math.abs(hour-12))/2,0,1);t.rain.value=+shower.visible
 const ship=current()
 t.wake.value[0].set(px,-py,ship?.obj.rotation.y||0,aquatic()?Math.min(1,H(vx,vz)/10):0)
 t.sheen.value=(dusk.active?1:.48)*clamp(1-Math.abs(hour-17.6)/1.45,0,1)*clamp((18.2-hour)*4,0,1)}
 context()
 let elev=.15+floorY
 if(!room&&!aquatic()&&bridges.some(u=>Math.abs(px-u)<2.35)&&Math.abs(py-bank(canal,px)-3)<5)elev+=.33
 if(!room&&Math.abs(py-balaiY)<3&&balaiX.some(c=>Math.abs(px-c)<4))elev+=.37
 pos(halo,px,py,elev+.04);halo.visible=!aquatic();halo.scale.setScalar(ride==='jalan'?.68:1.35)
 pos(hero,px,py,elev+jumpY);hero.visible=!aquatic()
 drive(a,b,elev)
 if(ride==='sepeda')pedals.pose(hero)
 $('tip').hidden=time>notice
 let span=(room===3?Math.max(22,17*innerWidth/innerHeight):room===1?Math.max(40,32*innerWidth/innerHeight):room?Math.max(34,25*innerWidth/innerHeight):Math.max(27,27*innerWidth/innerHeight)*(aquatic()?1.62:1))/zoom
 const titleView=!active&&!room&&!$('mainMenu').hidden
 if(titleView)span=Math.max(62,innerWidth/innerHeight*53)
 else if(!active&&time===0)span=62
 let tx=room===3?px*.35:room===1?px*.69:room?px*.72:px,ty=room===3?py*.3:room===1?py*.78+1:room?py*.72:py
 if(titleView){tx=-12;ty=18}
 if(followX===null||titleView){followX=tx;followY=ty}
 let x=followX=THREE.MathUtils.damp(followX,tx,15,dt),y=followY=THREE.MathUtils.damp(followY,ty,15,dt)
 cam.left=-span/2;cam.right=span/2;cam.top=span*innerHeight/innerWidth/2;cam.bottom=-cam.top;cam.updateProjectionMatrix()
 cam.position.set(x-260*si,185+floorY,-y+260*co);cam.lookAt(x,1.15+floorY,-y);cam.updateMatrixWorld();placeChat();compass(dial,theta,hour)
 for(let [o,w] of markers){let h=clamp(27*span/innerWidth,1.05,3.7);o.scale.set(w*h,h,1);o.material.visible=H(o.position.x-px,o.position.z+py)<Math.min(37,span*.65)}
 for(let [m,X,Y] of batches)m.visible=H(X-px,Y-py)<Math.max(span,span*innerHeight/innerWidth)*1.22+28
 $('dir').hidden=!task||dist(task.a,task.b)<4
 if(task){let dx=task.a-px,dy=task.b-py;let angle=Math.atan2(-.58*(dx*si+dy*co),dx*co-dy*si);$('dir').style.transform='translate(-50%,-50%) rotate('+angle+'rad) translateX(71px)'}
 if(active&&multiplayer)multiplayer.tick(dt,stateForPeer(),span)
 visibility.update(cam,new THREE.Vector3(px,aquatic()?-.7:elev+jumpY,-py),room,dt);renderer.render(scene,dusk.view(dt,cam,span,hero,halo,markers,batches,solar(hour),clamp(1-Math.abs(Math.abs(hour-12)-5.8)/2,0,1),clamp((7.6-Math.abs(hour-12))/2,0,1),hour))
}
function loop(t){let dt=Math.min(.083,(t-last)/1000);last=t
 if(festival?.active){
 if(dirty){renderer.setSize(innerWidth,innerHeight,false);dirty=false}
 festival.frame(dt);requestAnimationFrame(loop);return
 }
 if(dirty){renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));renderer.setSize(innerWidth,innerHeight,false);dirty=false;tick(0)}
 else if(active)tick(dt);if(!active)account.preview(t);requestAnimationFrame(loop)}
function decode(id){let s=atob($('data'+id).textContent),arr=new Uint8Array(s.length);for(let i=0;i<s.length;i++)arr[i]=s.charCodeAt(i);return arr}
function stateForPeer(){
 const water=ride==='sampan'?1:ride==='perahu motor'?2:0
 return {jump:jumpTime,reel:fish.reel,fishing:fish.seat,username:account.username(),room:room===3?address.id+3:room,x:px,y:water?current().obj.position.y:ride==='sepeda'?cycle.position.y:hero.position.y,z:-py,rot:water?current().obj.rotation.y:hero.rotation.y,gender:account.gender(),look:account.look(),cycling:ride==='sepeda',water}
}
async function load(){
 let loader=new GLTFLoader()
 let g=(await loader.loadAsync('./map.glb')).scene
 g.updateMatrixWorld(true)
 let groups=new Map()
 for(let o of [...g.children]){
 if(o.name.startsWith('Balai_terbuka')){
  o.position.x=balaiX[o.position.x<0?0:1]
  o.position.z=-balaiY
  o.updateMatrixWorld(true)
 }
 let a=o.position.x,b=-o.position.z,k=o.name
 if(/^(Jalan_kampung|Warung|Pengunjung|Tenda)/.test(k))continue
 if(k.startsWith('Sampan')){if(!boat){boat=o.clone();land.add(boat)}continue}
 if(k.startsWith('Rumah')){const r=3.7*o.scale.x;walls.push([a,b,r,r]);houses.push({a,b,r,id:houses.length+1})}
 if(/^(Pohon|Palem)/.test(k))walls.push([a,b,.66,.66])
 if(k.startsWith("Istana")&&k.includes("ruang_utama"))emblem(o)
 if(/^(Istana.*utama|Masjid|Dermaga$)/.test(k))joinery(o)
 if(obstacle.test(k)){land.add(o);visibility.add(o);batches.push([o,a,b]);continue}
 o.traverse(m=>{if(!m.isMesh||/^(Daratan|Riak)/.test(k)&&['wave','aqua'].includes(m.material.name)||k==='Daratan'&&['pave','path'].includes(m.material.name))return;let key=m.geometry.uuid+m.material.uuid+'_'+Math.floor(a/20)+'_'+Math.floor(b/20)
 if(!groups.has(key))groups.set(key,[m,a,b,[]]);groups.get(key)[3].push(m.matrixWorld.clone())})}
 walls.push([-9,37,9,13],[-26,37,4.6,12],[8,37,4.6,12],[29,-4,16.9,14.8],[-9,-1,1.3,1.4],[-35,-8,2.8,16])
 for(let [m,a,b,ms] of groups.values()){let batch=new THREE.InstancedMesh(m.geometry,new THREE.MeshLambertMaterial({color:m.material.color,side:THREE.DoubleSide}),ms.length);batch.material.name=m.material.name;if(m.material.name==='river')waters.push(movingWater(batch.material,[north,south,canal]));ms.forEach((mat,i)=>batch.setMatrixAt(i,mat));batch.computeBoundingSphere();land.add(batch);if(a||b)batches.push([batch,a,b])}
 streets(land);hall(mosque,box)
 let interior=(await loader.loadAsync('./jami.glb')).scene
 for(const o of interior.children){
 if(o.name.startsWith('Mimbar')||o.name.startsWith('Sajadah')){o.position.z*=-1;o.rotateOnWorldAxis(new THREE.Vector3(0,1,0),Math.PI)}
 }
 expandHall(interior);mosque.add(interior)
 for(const part of interior.children)if(/^(Galeri|Tangga|Struktur|Dinding|Kandil)/.test(part.name))visibility.add(part,2)
 for(const o of furniture)visibility.add(o,1)
 mosque.visible=palace.visible=false
 scene.traverse(o=>{
 if(!o.isMesh)return
 finish(o.material)
 o.castShadow=!o.material.transparent&&!['river','wave','grass','path','pave'].includes(o.material.name)
 o.receiveShadow=!o.material.transparent
 })
 vehicles[1].obj=boat;const models=await Promise.all(['Jelajah-Sambas-V2','Jelajah-Putri'].map(n=>loader.loadAsync('./'+n+'.glb')))
 multiplayer=nearby(scene,models,open,resume,tip,stateForPeer,[boat,speedboat],(peers,denied)=>{fish.sync(peers);if(denied&&fish.fishing){dusk.end();tip("Kursi sudah diambil. Pilih kursi lain.")}})
 $('duoEntry').onclick=()=>multiplayer.online()
 account=profiles(models,hero,open,()=>{if(wantOnline){wantOnline=false;multiplayer.online()}else resume()},settings,{get:()=>stamps,set:v=>{stamps=v}})
 festival=setupFestival({visibility,scene,land,box,person,renderer,markers,hero,halo,walkers,batches,actors:people})
 ready=true
 let menuOnce=false
 try{menuOnce=sessionStorage.getItem('sambas.menuOnce')==='1';sessionStorage.removeItem('sambas.menuOnce')}catch{}
 if(account.restore()&&!menuOnce){
  $('mainMenu').hidden=true;resume()
  const unlock=()=>{document.removeEventListener('pointerdown',unlock);document.removeEventListener('keydown',unlock);audioStart()}
  document.addEventListener('pointerdown',unlock)
  if(!MOBILE)document.addEventListener('keydown',unlock)
 }else mainMenu()
 requestAnimationFrame(loop);setTimeout(()=>$('splash').hidden=true,Math.max(0,1550-performance.now()+launch))}
load().catch(e=>{$('splash').hidden=true;$('body').textContent='Gagal memuat peta. '+e.message;console.error(e)})
