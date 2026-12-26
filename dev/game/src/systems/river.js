import * as T from 'three'

// Encode bank distance and flow direction once, without extra scene renders.
function shoreline(banks){
 const n=banks?512:128,data=new Uint8Array(n*n*4)
 const height=(p,x)=>{
  let i=1;while(i<p.length-1&&p[i][0]<x)i++
  const [a,b]=p[i-1],[c,d]=p[i]
  return b+(x-a)*(d-b)/(c-a)
 }
 for(let i=0;i<n;i++){
  const x=(i+.5)*224/n-112
  const [left,right,canal]=banks?banks.map(p=>-height(p,x)):[0,0,0]
  for(let j=0;j<n;j++){
   const z=(j+.5)*224/n-112,k=(j*n+i)*4
   const fork=Math.min(x-22-(z-86)*.48,40+(z-71)*.3-x,z-74+(x-22)*5/6)
   const d=banks?Math.max(Math.min(z-left,right-z),fork,3-Math.abs(z-canal+3)):16.3-Math.abs(z)
   data[k]=Math.round(T.MathUtils.clamp(d/10,0,1)*255)
   data[k+1]=banks?Math.round(255*T.MathUtils.smoothstep(fork-Math.min(z-left,right-z),-3,5)):0
   data[k+2]=data[k+3]=255
  }
 }
 const map=new T.DataTexture(data,n,n)
 map.magFilter=map.minFilter=T.LinearFilter;map.needsUpdate=true
 return map
}
export function movingWater(mat,banks=null){
 const clock={value:0,sheen:{value:0},day:{value:1},rain:{value:0},wake:{value:Array.from({length:5},()=>new T.Vector4(0,0,0,0))}}
 if(banks){mat.transparent=true;mat.depthWrite=false;mat.forceSinglePass=false}
 const coast={value:shoreline(banks)}
 mat.customProgramCacheKey=()=> 'sambas-clear-4'
 mat.onBeforeCompile=s=>{
  Object.assign(s.uniforms,{flowTime:clock,sheenGold:clock.sheen,dayLevel:clock.day,storm:clock.rain,bankMap:coast,craft:clock.wake})
  s.vertexShader='varying vec3 riverPos;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
   vec4 rp=vec4(transformed,1.);
   #ifdef USE_INSTANCING
    rp=instanceMatrix*rp;
   #endif
   riverPos=(modelMatrix*rp).xyz;`)
  s.fragmentShader=`varying vec3 riverPos;
  uniform float flowTime,sheenGold,dayLevel,storm;
  uniform sampler2D bankMap;
  uniform vec4 craft[5];
  `+s.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
   vec2 q=riverPos.xz;
   vec2 coast=texture2D(bankMap,clamp(q/224.+.5,0.,1.)).rg;
   vec2 p=mix(vec2(q.x,q.y+.14*q.x),vec2(q.y,-q.x+.39*q.y),coast.y);
   float t=flowTime, drift=p.x-t*1.12;
   float a=sin(.85*drift+sin(.45*p.y+t*.27));
   float b=sin(2.95*p.y+.73*a+.31*drift-t*.46);
   float c=sin(6.7*p.y+1.75*a+.85*drift+t*.57);
   float fine=1.-smoothstep(.15,.8,fwidth(p.y));
   float ripple=.47*b+.33*a+.2*c*fine;
   if(storm>.5){
    vec2 cell=floor(q*1.38);float age=fract(t*1.9+fract(sin(dot(cell,vec2(37.4,81.2)))*318.73));
    float radius=length(fract(q*1.38)-.5);
    ripple+=fine*(1.-age)*.66*(1.-smoothstep(.012,.055,abs(radius-.43*age)));
   }
   float shallow=1.-smoothstep(.02,.86,coast.x+.04*ripple);
   float rim=1.-smoothstep(.0,.073,coast.x+.023*b);
   float wakeFoam=0.;
   for(int i=0;i<5;i++){
    vec4 boat=craft[i];
    if(boat.w>.025){
     vec2 r=q-boat.xy,heading=vec2(cos(boat.z),-sin(boat.z));
     float aft=-dot(r,heading),side=abs(dot(r,vec2(-heading.y,heading.x)));
     float edge=side-(.72+.23*aft+.13*b);
     float foam=1.-smoothstep(.05,.46,abs(edge));
     wakeFoam+=boat.w*smoothstep(-2.,1.,aft)*(1.-smoothstep(3.,12.,aft))*
       (foam*(.68+.28*c)+.27*(1.-smoothstep(.05,.8,side))*smoothstep(2.,4.,aft));
    }
   }
   vec3 water=mix(vec3(.021,.255,.315),vec3(.137,.576,.51),shallow);
   water=mix(water,vec3(.095,.236,.277),storm*.64);
   water=mix(water,vec3(.28,.125,.155),sheenGold*.76);
   water*=1.+.14*ripple+.05*sin(.56*p.y+.32*a);
   float fleck=smoothstep(.65,.94,ripple)*fine;
   diffuseColor.rgb=mix(water,vec3(.73,.97,.94),clamp(.27*rim+.46*fleck+wakeFoam,0.,.94));
   vec3 viewRay=normalize(cameraPosition-riverPos);
   float fresnel=pow(1.-clamp(viewRay.y+.06*ripple,0.,1.),3.);
   float glint=exp(-13.*abs(viewRay.x-.174+.052*b+.03*c));
   float surfaceMask=smoothstep(-1.13,-1.01,riverPos.y);
   float lace=sin(3.7*p.x+.9*b+t*.63)+cos(4.2*p.y+1.3*a-t*.74);
   float caustic=fine*pow(max(0.,1.-abs(lace)*.98),5.);
   vec3 bed=mix(vec3(.009,.19,.22),vec3(.27,.53,.38),shallow);
   bed+=vec3(.09,.17,.12)*caustic*(.25+.75*shallow);
   bed*=.88+.12*sin(1.8*p.x+b)*cos(1.5*p.y+a);
   diffuseColor.rgb=mix(bed,diffuseColor.rgb,surfaceMask);
   diffuseColor.a=mix(1.,clamp(.24+.19*coast.x+.39*fresnel+.19*storm+.37*fleck+wakeFoam,.2,1.),surfaceMask);
   `).replace('#include <normal_fragment_maps>',`#include <normal_fragment_maps>
    normal=normalize(normal+mat3(viewMatrix)*vec3(.068*a,0.,.12*b+.06*c*fine)*surfaceMask);`)
    .replace('#include <opaque_fragment>',`
    outgoingLight+=surfaceMask*(.14+.86*dayLevel)*(
     vec3(.21,.33,.41)*fresnel+vec3(.36,.52,.53)*fleck+
     vec3(1.,.48,.12)*sheenGold*(glint*(.48+.45*b+.27*fleck)+.32*fresnel));
    #include <opaque_fragment>`)
 }
 return clock
}

// Schools share a single draw call. Keep each swimming loop inside both banks.
export function schools(parent,bank,north,south){
 const groups=[[-28,40],[-17,44],[-48,48],[-78,52],[-91,66],[-60,68],[-33,69],[-6,59],[8,43],[20,64],[39,48],[58,36],[77,32],[96,25]]
 const shapes=new T.InstancedMesh(new T.SphereGeometry(1,9,6),new T.MeshLambertMaterial({flatShading:true}),groups.length*6*4)
 shapes.frustumCulled=false
 parent.add(shapes)
 const pose=new T.Object3D(),c=new T.Color()
 for(let i=0;i<shapes.count;i++)shapes.setColorAt(i,c.setHex([0x075066,0xbde2a2,0xff7942,0xe89131][i%4]))
 return time=>{
  let n=0
  groups.forEach(([x,z],i)=>{
   const t=time*(.35+i%4*.05)+i*2
   for(let j=0;j<6;j++){
    const u=t-j*.24,a=x+(3+j*.23)*Math.sin(u),b=T.MathUtils.clamp(z+(1.5+j*.23)*Math.cos(u)+j*.26,-bank(north,a)+2,-bank(south,a)-2)
    const h=-1.36-.18*Math.sin(time+j),yaw=Math.atan2(.55*Math.sin(u),Math.cos(u)),swim=Math.sin(time*9+j)
    function part(offset,y,w,r,d,angle){
     pose.position.set(a+offset*Math.cos(yaw),h+y,b-offset*Math.sin(yaw))
     pose.rotation.set(0,yaw+angle,0);pose.scale.set(w,r,d);pose.updateMatrix()
     shapes.setMatrixAt(n++,pose.matrix)
    }
    part(0,0,.43,.13,.112,.06*swim)
    part(.03,-.04,.35,.118,.116,0)
    part(-.45,0,.15,.16,.032,.65*swim)
    part(-.07,.12,.108,.06,.024,0)
   }
  })
  shapes.instanceMatrix.needsUpdate=true
 }
}
