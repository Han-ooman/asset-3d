import * as T from 'three'

// Seconds from jump input. Exact ballistic arc is independent of render rate.
export const loadTime=.08,airTime=.53,landTime=.15,gravity=33
export const duration=loadTime+airTime+landTime
export function altitude(t){
 const u=T.MathUtils.clamp(t-loadTime,0,airTime)
 return gravity*.5*u*(airTime-u)
}
// Contact, compression, passing, up, opposite contact and the swing leg.
const gait=[
 [.276,.012,-.16,.42,.14], [.144,0,0,.31,.13],
 [0,0,0,0,.18],[-.142,.012,.09,-.33,.3],
 [-.276,.061,.38,-.43,.39],[-.20,.166,.56,-.28,.43],
 [.01,.134,.29,0,.34],[.226,.061,-.07,.28,.21]
]
// Bend, push, rise, apex, descent, impact, recovery.
// [time, pelvis drop, torso pitch, thigh flexion, knee bend, ankle, arm, elbow]
const leap=[
 [0,0,0,0,0,0,0,.13],[.055,.115,.46,.69,1.28,0,.93,.25],
 [.08,0,.21,.08,.17,.18,-.78,.31],[.19,-.015,-.05,.08,.32,.47,-2.49,.2],
 [.325,.006,-.11,.36,.48,.27,-2.72,.15],[.51,.015,.02,.62,.64,-.14,-1.32,.28],
 [.61,0,.1,.1,.19,0,-.47,.14],[.665,.117,.42,.69,1.3,0,.49,.24],
 [duration,0,0,0,0,0,0,.13]
]
function jumpPose(t){
 const i=Math.max(1,leap.findIndex(r=>r[0]>=t))
 const a=leap[i-1],b=leap[i],f=T.MathUtils.smoothstep(t,a[0],b[0])
 return a.map((v,j)=>v+(b[j]-v)*f)
}
export function rig(obj,model){
 const mixer=new T.AnimationMixer(obj)
 mixer.clipAction(T.AnimationClip.findByName(model.animations,'Idle')).play()
 const bones={}
 obj.traverse(o=>{if(o.isBone)bones[o.name]=o})
 const hip=bones.Hips,rest=hip.position.clone(),base=new Map()
 let phase=0,t=0,blend=0
 const quat=new T.Quaternion(),axis=new T.Vector3(1,0,0)
 function rotate(name,pitch,yaw=0,roll=0){
  const b=bones[name]
  if(!base.has(b))base.set(b,b.quaternion.clone())
  else base.get(b).copy(b.quaternion)
  b.quaternion.premultiply(quat.setFromAxisAngle(axis,pitch))
  if(yaw)b.rotateY(yaw)
  if(roll)b.rotateZ(roll)
 }
 return (dt,speed=0,jump=-1)=>{
  for(const [b,q] of base)b.quaternion.copy(q)
  hip.position.copy(rest)
  mixer.update(dt);t+=dt
  const j=jump>=0&&jump<duration?jumpPose(jump):null
  blend=T.MathUtils.damp(blend,Math.min(1,speed/1.6),17,dt)
  const w=j?0:blend
  phase=(phase+dt*Math.min(2.65,speed/1.36))%1
  const a=phase*Math.PI*2,sway=Math.cos(a)*w
  const drop=j?j[1]:w*(.029+.026*Math.sin(2*a))
  hip.position.y-=drop;hip.position.x+=.028*w*Math.sin(a)
  rotate('Hips',0,-.1*sway,.034*sway)
  rotate('Chest',j?j[2]:.074*w+.025*Math.sin(t*2.1),.19*sway,-.03*sway)
  rotate('Head',j?-.55*j[2]:-.043*w+.022*Math.sin(t*1.7),-.09*sway)
  for(const k of ['L','R']){
   const u=((phase+(k==='L'?0:.5))%1)*8,i=Math.floor(u),f=u-i
   const [z,h,toe,arm,elbow]=gait[i].map((v,n)=>v+(gait[(i+1)%8][n]-v)*f)
   const y=.65-drop-h,dist=Math.min(.65,Math.hypot(y,z))
   const knee=Math.acos(T.MathUtils.clamp((dist*dist-.42**2-.23**2)/(2*.42*.23),-1,1))
   const thigh=Math.atan2(z,y)+Math.atan2(.23*Math.sin(knee),.42+.23*Math.cos(knee))
   const flex=j?j[3]:thigh*w,bend=j?j[4]:knee*w
   rotate('Thigh'+k,-flex)
   rotate('Shin'+k,bend)
   rotate('Foot'+k,flex-bend+(j?j[5]:toe*w))
   rotate('UpperArm'+k,j?j[6]:arm*w,0,(k==='L'?1:-1)*(j?.14:.018))
   rotate('Forearm'+k,-(j?j[7]:elbow*w))
  }
 }
}
