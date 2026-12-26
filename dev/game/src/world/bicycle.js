import * as T from 'three'
const V=T.Vector3,Q=T.Quaternion
const up=new V(0,1,0),seat=-.21,hip=1.0,crank=.166,radius=.347
const rubber=0x152436,metal=0xe4e1cd,paint=0x078b73,trim=0xffbc32
export function bicycle(root){
 const mats=new Map()
 function mesh(parent,geo,color,x,y,z=0){
  if(!mats.has(color))mats.set(color,new T.MeshLambertMaterial({color}))
  let m=new T.Mesh(geo,mats.get(color));m.position.set(x,y,z);parent.add(m);return m
 }
 function tube(parent,a,b,r,c){
  let p=new V(...a),q=new V(...b),v=q.clone().sub(p)
  let m=mesh(parent,new T.CylinderGeometry(r,r,v.length(),8),c,...p.lerp(q,.5).toArray())
  m.quaternion.setFromUnitVectors(up,v.normalize());return m
 }
 const wheels=[],pedals=[]
 for(const sign of [-1,1]){
  const w=new T.Group();w.position.set(sign*.574,radius,0);wheels.push(w);root.add(w)
  mesh(w,new T.TorusGeometry(.311,.036,7,30),rubber,0,0)
  mesh(w,new T.TorusGeometry(.276,.013,5,30),metal,0,0)
  for(let n=0;n<6;n++)mesh(w,new T.BoxGeometry(.55,.011,.011),metal,0,0).rotation.z=n*Math.PI/6
  mesh(w,new T.BoxGeometry(.056,.033,.035),trim,.223,0)
  tube(w,[0,0,-.07],[0,0,.07],.043,paint)
  for(let [a,b] of [[[-.574,.347],[-.17,.78]],[[-.574,.347],[0,.338]],[[.574,.347],[.397,.854]]])
   tube(root,[...a,sign*.055],[...b,sign*.035],.022,paint)
  tube(root,[.32,1.2,sign*.19],[.32,1.2,sign*.352],.033,rubber)
 }
 tube(root,[0,.338,0],[seat,.91,0],.036,paint)
 tube(root,[0,.338,0],[.421,.8,0],.04,paint)
 tube(root,[-.16,.756,0],[.397,.854,0],.028,trim)
 tube(root,[.397,.854,0],[.32,1.2,0],.028,metal)
 tube(root,[.32,1.2,-.24],[.32,1.2,.24],.023,metal)
 mesh(root,new T.SphereGeometry(1,12,6),0x522f2a,seat,.902).scale.set(.157,.05,.105)
 mesh(root,new T.TorusGeometry(.099,.019,6,18),rubber,0,.338,.07)
 const hub=new T.Group();hub.position.set(0,.338,0);root.add(hub)
 for(const s of [1,-1]){
  tube(hub,[0,0,-s*.084],[s*crank,0,-s*.084],.021,metal)
  const pad=mesh(hub,new T.BoxGeometry(.128,.034,.157),rubber,s*crank,0,-s*.158)
  pedals.push(pad)
 }
 let phase=0;const saved=new Map()
 return {wheels,pedals,release(){for(const [b,q] of saved)b.quaternion.copy(q);saved.clear()},advance(distance){
  for(const wheel of wheels)wheel.rotation.z=(wheel.rotation.z-distance/radius)%(2*Math.PI)
  phase=(phase-distance/1.04)%(2*Math.PI)
  hub.rotation.z=phase
  for(const p of pedals)p.rotation.z=-phase
 },pose(hero){
  const model=hero.children[0]
  if(!model)return
  const bone=n=>{const b=model.getObjectByName(n);if(!saved.has(b))saved.set(b,b.quaternion.clone());return b}
  const hips=bone('Hips'),chest=bone('Chest')
  root.updateWorldMatrix(true,false)
  hero.rotation.y=root.rotation.y+Math.PI/2
  hero.position.copy(root.localToWorld(new V(seat,hip,0)))
  hero.updateWorldMatrix(true,false)
  const at=b=>b.getWorldPosition(new V())
  hero.position.add(hero.position.clone().sub(at(hips)))
  const relative=(x,y,z)=>root.localToWorld(new V(x,y,z))
  chest.rotateX(.32);bone('Neck').rotateX(-.26)
  for(let i=0;i<2;i++){
   const s=i===0?1:-1,k=s>0?'L':'R'
   const target=at(pedals[i]).add(new V(-.079,.164,0).applyQuaternion(root.quaternion))
   bend(bone('Thigh'+k),bone('Shin'+k),bone('Foot'+k),target,relative(.7,.66,-s*.24))
   bend(bone('UpperArm'+k),bone('Forearm'+k),bone('Hand'+k),relative(.32,1.245,-s*.27),relative(-.1,1.05,-s*.5))
  }
 }}
}
// Solve a two-segment chain in world space, preserving the end bone orientation.
export function bend(a,b,c,target,pole){
 const pos=o=>o.getWorldPosition(new V()),rot=o=>o.getWorldQuaternion(new Q())
 const start=pos(a),mid=pos(b),end=pos(c),orientation=rot(c)
 const len=start.distanceTo(mid),lower=mid.distanceTo(end)
 const axis=target.clone().sub(start),d=T.MathUtils.clamp(axis.length(),Math.abs(len-lower)+.00001,len+lower-.00001)
 axis.normalize()
 const x=(d*d+len*len-lower*lower)/(2*d)
 const out=pole.sub(start).projectOnPlane(axis).normalize()
 const joint=start.clone().addScaledVector(axis,x).addScaledVector(out,Math.sqrt(Math.max(0,len*len-x*x)))
 function point(o,child,to){
  const pivot=pos(o),v=pos(child).sub(pivot).normalize()
  const q=new Q().setFromUnitVectors(v,to.clone().sub(pivot).normalize()).multiply(rot(o))
  o.quaternion.copy(rot(o.parent).invert().multiply(q))
 }
 point(a,b,joint);point(b,c,target)
 c.quaternion.copy(rot(b).invert().multiply(orientation))
}
