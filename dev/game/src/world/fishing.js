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
 const crank=new T.Group();crank.name='Crank';crank.position.set(-.21,.965,.48);g.add(crank)
 rod(crank,[0,0,0],[0,-.085,.03],.015,gold)
 rod(crank,[0,-.085,.03],[.09,-.085,.03],.024,teal)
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
export function angling(land,pin,walls,save=()=>true){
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
  const crank=stick.getObjectByName('Crank')
  rig.visible=false;rigs.push({crank,rig,stick,bob,carp,line,ring})
 }
 pin(land,spots[2],-edge,'Memancing','#09635d',2.55)
 const foam=new T.InstancedMesh(new T.IcosahedronGeometry(.034),new T.MeshBasicMaterial({color:0xcbffff}),24)
 foam.frustumCulled=false;land.add(foam)
 const pose=new T.Object3D(),hand=new T.Group()
 land.add(hand)
 oval(hand,0xc17a4f,0,0,0,.067,.076,.084)
 for(let i=0;i<4;i++)oval(hand,0xe9a573,-.046,.044-i*.028,.027,.036,.018,.049)
 rod(hand,[0,0,0],[.28,-.24,-.51],.083,teal)
 rod(hand,[.045,-.039,-.082],[.066,-.057,-.12],.088,gold)
 let result='',local,others=[],clock=0,phase='idle',timer=0,total=0
 const occupied=x=>others.some(p=>p.fishing===x)
 function cast(){phase='wait';timer=3+Math.random()*4}
 function pull(){
  if(phase==='reel')return
  if(phase==='bite'){phase='reel';timer=1.65}
  else if(phase==='wait'){phase='early';timer=1.1}
  else cast()
 }
 return {get reel(){return phase==='reel'},get seat(){return local},get fishing(){return local!=null},
  near(a,b){return spots.filter(x=>Math.hypot(a-x,b+edge)<2.45).sort((x,y)=>Math.abs(a-x)-Math.abs(a-y))[0]},
  occupied,start(x){local=x;total=0;cast()},stop(){local=undefined;phase='idle'},pull,
  sync(list){others=list},
  tick(dt,button){
   clock+=dt
   if(local!=null){
    timer-=dt
    if(timer<=0){
     if(phase==='wait'){phase='bite';timer=1.65}
     else if(phase==='reel'){
      phase='caught';timer=3;total++
      const grams=150+Math.floor(Math.random()*1851)
      result=save(grams)?grams+' g masuk Ember':'Penyimpanan penuh'
     }
     else if(phase==='bite'){phase='miss';timer=1.4}
     else cast()
    }
    button.textContent=({wait:'Tunggu sambaran…',bite:'STRIKE! · Tarik kail!',reel:'Menggulung…',caught:'Dapat ikan! '+result,miss:'Ikan lepas · Coba lagi',early:'Terlalu cepat'})[phase]+'  ·  '+total
    button.style.background=phase==='bite'?'#79f6af':'#ffd385'
   }
   hand.visible=foam.visible=false
   rigs.forEach(({crank,rig,stick,bob,carp,line,ring},i)=>{
    const own=local===spots[i]
    rig.visible=own||occupied(spots[i])
    if(!rig.visible)return
    const bite=own&&phase==='bite',caught=own&&phase==='caught',t=clock+i
    const reel=own?phase==='reel':others.some(p=>p.fishing===spots[i]&&p.reel)
    const lift=caught?1:own&&reel?1-timer/1.65:0
    crank.rotation.x=reel?clock*15:0
    if(own&&reel){
     hand.visible=true
     hand.position.set(local-.135,1.115-.085*Math.cos(clock*15)-.03*Math.sin(clock*15),edge+.48-.085*Math.sin(clock*15)+.03*Math.cos(clock*15))
    }
    stick.rotation.x=-.02*Math.sin(t*2)-(bite?.06*Math.sin(t*18):0)-lift*.15
    if(own&&reel)hand.position.sub(rig.position).applyQuaternion(stick.quaternion).add(rig.position)
    bob.position.set(.15*Math.sin(t),-1.14+.028*Math.sin(t*3)-(bite?.17*Math.abs(Math.sin(t*9)):0)+lift*2.74,6.3-lift*3.6)
    if(bite||reel){
     foam.visible=true
     for(let j=0;j<24;j++){
      const u=(clock*1.9+j*.137)%1
      pose.position.set(spots[i]+bob.position.x+Math.sin(j*4)*u*.62,-.99+u*(1-u)*1.8,edge+bob.position.z+Math.cos(j*4)*u*.62)
      pose.scale.setScalar(1-u);pose.updateMatrix();foam.setMatrixAt(j,pose.matrix)
     }
     foam.instanceMatrix.needsUpdate=true
    }
    const tip=new V(-.03,1.95,3.58).applyQuaternion(stick.quaternion)
    beam(line,tip,bob.position.clone().add(new V(0,.31,0)))
    ring.visible=!caught;ring.position.set(bob.position.x,-1.125,bob.position.z)
    ring.scale.setScalar(.1+(t*(bite?2.4:.65)%1)*(bite?.76:.35))
    carp.visible=caught||reel;carp.position.copy(bob.position);carp.position.y-=.77
    carp.rotation.z=1.32+.23*Math.sin(t*13);carp.rotation.y=.55*Math.sin(t*7)
   })
  }}
}
export function sit(body,x,reel=false){
 const bone=n=>body.children[0].getObjectByName(n)
 body.rotation.y=0;body.position.set(x,.15,edge)
 const at=(a,h,d)=>new V(x+a,.15+h,edge+d)
 body.position.add(at(0,.66,0).sub(bone('Hips').getWorldPosition(new V())))
 for(const s of [-1,1]){
  const k=s>0?'L':'R'
  bend(bone('Thigh'+k),bone('Shin'+k),bone('Foot'+k),at(.17*s,.14,.42),at(.17*s,.65,.8))
  bend(bone('UpperArm'+k),bone('Forearm'+k),bone('Hand'+k),reel&&s<0?at(-.135,.965-.09*Math.cos(performance.now()*.015),.48-.09*Math.sin(performance.now()*.015)):at(-.28,1.08,.36+.15*s),at(s*.46,.83,.15))
 }
}
