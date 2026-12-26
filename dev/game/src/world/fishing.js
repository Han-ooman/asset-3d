import * as T from 'three'
import {bend} from './bicycle.js'
export const spots=[-32,-30,-28,-26,-24],edge=34.18
const V=T.Vector3,up=new V(0,1,0),gold=0xffbc43,red=0xf34b27,ink=0x142d36,teal=0x087366,ivory=0xfff1c1
const mats=new Map()
function mesh(parent,geo,c,x,y,z){
 if(!mats.has(c))mats.set(c,new T.MeshStandardMaterial({color:c,flatShading:true,roughness:.65}))
 const m=new T.Mesh(geo,mats.get(c));m.position.set(x,y,z);parent.add(m);return m
}
function beam(m,a,b){
 const v=b.clone().sub(a)
 m.position.lerpVectors(a,b,.5);m.scale.y=v.length();m.quaternion.setFromUnitVectors(up,v.normalize())
 return m
}
function rod(g,a,b,r,c){return beam(mesh(g,new T.CylinderGeometry(r,r,1,8),c,0,0,0),new V(...a),new V(...b))}
function oval(g,c,x,y,z,w,h,d){
 const m=mesh(g,new T.SphereGeometry(1,12,8),c,x,y,z);m.scale.set(w,h,d);return m
}
export function chair(){
 const g=new T.Group();g.name='Kursi kayu'
 const plank=(x,y,z,w,h,d,c)=>mesh(g,new T.BoxGeometry(w,h,d),c,x,y,z)
 for(const s of [-1,1]){
  for(const t of [-1,1])plank(s*.32,.25,t*.26,.08,.5,.08,teal)
  plank(s*.32,.77,-.26,.08,.58,.08,teal)
  plank(s*.32,1.07,-.26,.1,.06,.1,gold)
  plank(0,.45,s*.25,.78,.1,.08,ink)
 }
 for(let i=0;i<5;i++)plank((i-2)*.158,.53,0,.15,.07,.68,i%2?0xad5528:0xce7836)
 for(let i=0;i<2;i++)plank(0,.81+i*.16,-.26,.6,.135,.07,0xb55c2e)
 return g
}
export function fish(){
 const g=new T.Group();g.name='Ikan sungai'
 oval(g,0x7dcac0,0,0,0,.37,.145,.105)
 oval(g,ivory,.025,-.045,0,.33,.106,.098)
 oval(g,0x176b70,-.02,.06,0,.31,.097,.09)
 for(const s of [-1,1]){
  oval(g,gold,.246,.028,s*.078,.035,.035,.018)
  oval(g,ink,.25,.03,s*.094,.021,.021,.009)
  oval(g,0xe37434,.04,-.04,s*.107,.096,.034,.012).rotation.z=.38
  oval(g,red,-.417,s*.06,0,.135,.052,.028).rotation.z=-s*.56
 }
 oval(g,0xd68030,-.08,.15,0,.112,.05,.019).rotation.z=-.25
 return g
}
export function tackle(){
 const g=new T.Group();g.name='Joran dan gulungan'
 const p=t=>[-.32+.29*t,1.04+.91*t,.23+3.35*t]
 rod(g,p(-.11),p(.12),.041,0xce8542)
 rod(g,p(.12),p(.52),.022,teal);rod(g,p(.52),p(1),.012,ink)
 for(const i of [-.1,.01,.07,.12,.51,.74,.98]){
  rod(g,p(i),p(i+.012),i<.13?.044:.024,gold)
  if(i>.12){const [x,y,z]=p(i);mesh(g,new T.TorusGeometry(.026,.006,5,10),gold,x,y-.029,z)}
 }
 rod(g,[-.3,1.11,.48],[-.3,.96,.48],.022,ink)
 rod(g,[-.39,.965,.48],[-.215,.965,.48],.079,gold)
 rod(g,[-.36,.965,.48],[-.24,.965,.48],.092,ink)
 rod(g,[-.21,.965,.48],[-.21,.88,.51],.014,gold)
 rod(g,[-.21,.88,.51],[-.14,.88,.51],.024,teal)
 return g
}
export function floatHook(){
 const g=new T.Group();g.name='Pelampung dan kail'
 oval(g,ivory,0,.025,0,.071,.126,.071)
 oval(g,red,0,.085,0,.074,.097,.074)
 rod(g,[0,.12,0],[0,.34,0],.014,red)
 rod(g,[0,.21,0],[0,.28,0],.016,gold)
 rod(g,[0,-.08,0],[0,-.45,0],.004,ivory)
 rod(g,[0,-.45,0],[0,-.57,0],.008,ink)
 mesh(g,new T.TorusGeometry(.048,.008,5,14,Math.PI*1.15),ink,.048,-.57,0).rotation.z=Math.PI
 rod(g,[.092,-.55,0],[.07,-.56,0],.009,ink)
 return g
}
export function angling(land,pin,walls){
 const rigs=[],base=chair(),pole=tackle(),hook=floatHook(),catchModel=fish()
 for(const x of spots){
  const stool=base.clone();stool.position.set(x,.15,edge);land.add(stool)
  walls.push([x,-edge,.59,.57])
  const rig=new T.Group();rig.position.copy(stool.position);land.add(rig)
  const stick=pole.clone(),bob=hook.clone(),carp=catchModel.clone()
  rig.add(stick,bob,carp)
  const line=rod(rig,[0,0,0],[0,1,0],.005,ivory)
  const ring=mesh(rig,new T.RingGeometry(.92,1,32),0xb1f8e2,0,0,0)
  ring.rotation.x=-Math.PI/2
  rig.visible=false;rigs.push({rig,stick,bob,carp,line,ring})
 }
 pin(land,spots[2],-edge,'Memancing','#09635d',2.55)
 let local,others=[],clock=0,phase='idle',timer=0,total=0
 const occupied=x=>others.some(p=>p.fishing===x)
 function cast(){phase='wait';timer=3+Math.random()*4}
 function pull(){
  if(phase==='bite'){total++;phase='caught';timer=3}
  else if(phase==='wait'){phase='early';timer=1.1}
  else cast()
 }
 return {get seat(){return local},get fishing(){return local!=null},
  near(a,b){return spots.filter(x=>Math.hypot(a-x,b+edge)<2.45).sort((x,y)=>Math.abs(a-x)-Math.abs(a-y))[0]},
  occupied,start(x){local=x;total=0;cast()},stop(){local=undefined;phase='idle'},pull,
  sync(list){others=list},
  tick(dt,button){
   clock+=dt
   if(local!=null){
    timer-=dt
    if(timer<=0){
     if(phase==='wait'){phase='bite';timer=1.65}
     else if(phase==='bite'){phase='miss';timer=1.4}
     else cast()
    }
    button.textContent=({wait:'Tunggu sambaran…',bite:'Tarik kail!',caught:'Dapat ikan! · Lempar lagi',miss:'Ikan lepas · Coba lagi',early:'Terlalu cepat'})[phase]+'  ·  '+total
    button.style.background=phase==='bite'?'#79f6af':'#ffd385'
   }
   rigs.forEach(({rig,stick,bob,carp,line,ring},i)=>{
    const own=local===spots[i]
    rig.visible=own||occupied(spots[i])
    if(!rig.visible)return
    const bite=own&&phase==='bite',caught=own&&phase==='caught',t=clock+i
    const lift=caught?Math.min(1,(3-timer)*2):0
    stick.rotation.x=-.02*Math.sin(t*2)-(bite?.06*Math.sin(t*18):0)-lift*.15
    bob.position.set(.15*Math.sin(t),-1.14+.028*Math.sin(t*3)-(bite?.17*Math.abs(Math.sin(t*9)):0)+lift*2.74,6.3-lift*3.6)
    const tip=new V(-.03,1.95,3.58).applyQuaternion(stick.quaternion)
    beam(line,tip,bob.position.clone().add(new V(0,.31,0)))
    ring.visible=!caught;ring.position.set(bob.position.x,-1.125,bob.position.z)
    ring.scale.setScalar(.1+(t*(bite?2.4:.65)%1)*(bite?.76:.35))
    carp.visible=caught;carp.position.copy(bob.position);carp.position.y-=.77
    carp.rotation.z=1.32+.23*Math.sin(t*13);carp.rotation.y=.55*Math.sin(t*7)
   })
  }}
}
export function sit(body,x){
 const bone=n=>body.children[0].getObjectByName(n)
 body.rotation.y=0;body.position.set(x,.15,edge)
 const at=(a,h,d)=>new V(x+a,.15+h,edge+d)
 body.position.add(at(0,.66,0).sub(bone('Hips').getWorldPosition(new V())))
 for(const s of [-1,1]){
  const k=s>0?'L':'R'
  bend(bone('Thigh'+k),bone('Shin'+k),bone('Foot'+k),at(.17*s,.14,.42),at(.17*s,.65,.8))
  bend(bone('UpperArm'+k),bone('Forearm'+k),bone('Hand'+k),at(-.28,1.08,.36+.15*s),at(s*.46,.83,.15))
 }
}
