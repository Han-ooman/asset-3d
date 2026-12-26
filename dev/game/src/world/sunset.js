import * as T from 'three'
export function sunset(scene,land,box,group,pin,walls,fish){
 const seats=[-21,1];let z=33.45
 for(const x of seats){
  const g=group(land)
  g.position.set(x,.12,z);g.rotation.y=-Math.PI/18
  for(const side of [-1,1]){
   for(const d of [-.23,.23])box(g,side*1.02,d,.24,.12,.48*.25,.48,0x175450)
   box(g,side*1.02,.29,.72,.105,.11,.95,0x175450)
   box(g,side*1.02,.29,1.21,.125,.13,.075,0xfdb748)
   box(g,side*1.02,0,.74,.13,.74,.07,0xd69646)
   box(g,side*1.02,-.24,.6,.09,.09,.28,0x175450)
  }
  for(let i=0;i<4;i++)box(g,0,.205-i*.15,.49,2.26,.137,.08,0xc17b40)
  for(let i=0;i<3;i++)box(g,0,.3,.74+i*.165,2.1,.075,.142,0x994d2d)
  walls.push([x,-z,1.52,.85])
  pin(land,x,-z,'Senja','#994329',2.4)
 }
 const eye=new T.PerspectiveCamera(55,1,.04,900)
 const uniforms={dir:{value:new T.Vector3()},glow:{value:0},light:{value:1}}
 const dome=new T.Mesh(new T.SphereGeometry(550,48,24),new T.ShaderMaterial({
  side:T.BackSide,depthWrite:false,uniforms,
  vertexShader:'varying vec3 ray; void main(){ray=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader:`varying vec3 ray;uniform vec3 dir;uniform float glow,light;
  void main(){
   vec3 v=normalize(ray);
   float h=max(0.,v.y),d=length(v-dir);
   vec3 base=mix(vec3(.012,.023,.078),vec3(.30,.68,.94),light);
   vec3 sky=mix(base,vec3(.17,.12,.36),glow);
   sky=mix(sky,vec3(.97,.235,.15),glow*exp(-4.*h));
   sky+=vec3(.68,.36,.06)*glow*exp(-10.*h);
   sky+=vec3(1.,.49,.1)*exp(-6.*d)*glow;
   sky=mix(sky,vec3(1.,.96,.58),smoothstep(-.03,.02,dir.y)*(1.-smoothstep(.042,.045,d)));
   gl_FragColor=vec4(sky,1.);
   #include <colorspace_fragment>
  }`
 }))
 dome.visible=false;scene.add(dome)
 const panel=globalThis.document?.createElement('div')??{firstChild:{},lastChild:{}}
 panel.id='senja'
 panel.innerHTML='<button id="sore">Tunggu senja</button><button id="bangkit">Berdiri</button>'
 globalThis.document?.body.append(panel)
 let x=null,t=0,leaving=false
 const end=()=>{leaving=true}
 panel.lastChild.onclick=end
 const fog=new T.Fog(0xffad86,24,100)
 return {
  get active(){return x!==null},end,
  near:(a,b)=>seats.find(s=>Math.hypot(s-a,b+z)<3.25),
  start(s,skip){
   x=s;leaving=false;z=fish.fishing?34.18:33.45
   panel.firstChild.textContent='Tunggu senja';panel.firstChild.style.background=''
   panel.firstChild.onclick=fish.fishing?fish.pull:skip
   document.body.classList.add('watch')
  },
  view(dt,cam,span,hero,halo,markers,batches,cycle,warm,light,hour){
   fish.tick(dt,panel.firstChild)
   if(x===null)return cam
   t=T.MathUtils.clamp(t+dt*(leaving?-1:1)/2.15,0,1)
   if(leaving&&!t){
    fish.stop();x=null;dome.visible=false;scene.fog=null;document.body.classList.remove('watch');return cam
   }
   panel.firstChild.hidden=!fish.fishing&&hour>=17&&hour<18
   const s=t*t*(3-2*t),aspect=innerWidth/innerHeight
   const aim=new T.Vector3(x,1.43,z).lerp(new T.Vector3(x-(fish.fishing?0:.08),fish.fishing?1.54:1.5,z+(fish.fishing?-.26:.45)),s)
   const from=cam.position.clone().sub(aim)
   const start=Math.atan2(from.x,from.z),diff=Math.PI-(fish.fishing?0:Math.PI/18)-start
   const angle=start+s*Math.atan2(Math.sin(diff),Math.cos(diff))
   const pitch=Math.asin(from.y/from.length())*(1-s)+(fish.fishing?.31:-.09)*s
   const distance=from.length()**(1-s)-s
   const fov=Math.min(78,(fish.fishing?62:52)/Math.min(1,aspect))
   eye.aspect=aspect
   eye.fov=360/Math.PI*Math.atan((span/(2*aspect)*(1-s)**2+Math.tan(fov*Math.PI/360)*s*s*s*(distance+1))/(distance+1))
   eye.position.copy(aim).addScaledVector(new T.Vector3(Math.sin(angle)*Math.cos(pitch),Math.sin(pitch),Math.cos(angle)*Math.cos(pitch)),distance)
   eye.lookAt(aim.clone().addScaledVector(new T.Vector3(Math.sin(angle)*Math.cos(pitch),Math.sin(pitch),Math.cos(angle)*Math.cos(pitch)),-1));eye.updateProjectionMatrix();eye.updateMatrixWorld()
   hero.visible=s<.56;halo.visible=false
   for(const [m] of markers)m.material.visible=false
   for(const [m] of batches)m.visible=true
   dome.position.copy(eye.position);dome.visible=true
   uniforms.dir.value.set(cycle.x,Math.sin((hour-6)*Math.PI/12),cycle.z).normalize()
   uniforms.glow.value=warm;uniforms.light.value=light
   fog.color.copy(scene.background);fog.near=distance+22;fog.far=distance+86;scene.fog=fog
   return eye
  }
 }
}
