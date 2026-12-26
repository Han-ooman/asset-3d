import * as T from 'three'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
const finishes={
 roof:'roof',tile:'roof',slate:'roof',slate2:'roof',wood:'grain',jati:'grain',merbau:'grain',ulin:'grain',kayu:'grain',glass:'glass',kaca:'glass',gold:'metal',bronze:'metal',tembaga:'metal',Emas:'metal',grass:'grass',pave:'stone',path:'stone'
}
const effects={
 roof:`float row=surfacePos.y*3.8;
 float along=(surfacePos.x+surfacePos.z)*1.95+.5*floor(row);
 float aa=1.-smoothstep(.24,.68,fwidth(row));
 float seam=smoothstep(.78,1.,fract(row))+.45*smoothstep(.88,1.,fract(along));
 diffuseColor.rgb*=1.+aa*(.105-.26*seam-.1*fract(row));`,
 grain:`float grain=sin(28.*surfacePos.y+1.8*sin(2.*surfacePos.x+surfacePos.z)+.95*sin(6.*surfacePos.z));
 diffuseColor.rgb*=1.+.084*grain*(1.-smoothstep(.05,.21,fwidth(surfacePos.y))); `,
 glass:`float band=smoothstep(.24,.8,fract(.33*surfacePos.y+.2*(surfacePos.x+surfacePos.z)));
 diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.27,.51,.54),.12+.19*band);`,
 metal:`diffuseColor.rgb*=1.05+.095*sin(surfacePos.y*5.+surfacePos.x);`,
 grass:`diffuseColor.rgb*=.975+.045*sin(surfacePos.x*.81+sin(surfacePos.z))+.044*cos(.35*surfacePos.z+.3*surfacePos.x);`,
 stone:`vec2 grid=surfacePos.xz*.57;
 grid.x+=.5*floor(grid.y);
 float edge=max(fract(grid.x),fract(grid.y));
 diffuseColor.rgb*=1.-.13*smoothstep(.95,1.,edge)*(1.-smoothstep(.04,.17,fwidth(surfacePos.z)));`
}
export function finish(mat){
 const type=finishes[mat.name]
 if(!type)return
 mat.customProgramCacheKey=()=> 'sambas-'+type
 mat.onBeforeCompile=s=>{
  s.vertexShader='varying vec3 surfacePos;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
  vec4 wp=vec4(transformed,1.);
  #ifdef USE_INSTANCING
   wp=instanceMatrix*wp;
  #endif
  surfacePos=(modelMatrix*wp).xyz;`)
  s.fragmentShader='varying vec3 surfacePos;\n'+s.fragmentShader.replace('#include <color_fragment>','#include <color_fragment>\n'+effects[type])
  if(type==='metal'||type==='glass')s.fragmentShader=s.fragmentShader.replace('#include <opaque_fragment>',`
  float shine=pow(max(dot(normal,normalize(normalize(vViewPosition)+vec3(-.38,.72,.55))),0.),20.);
  outgoingLight+=diffuseColor.rgb*(.12+.64*shine);
  #include <opaque_fragment>`)
 }
}
// One mesh per finish for fixed architectural trim.
export function joinery(root){
 const parts=new Map()
 function beam(x,y,z,w,h,d,c,angle=0){
  if(!parts.has(c))parts.set(c,[])
  parts.get(c).push(new T.BoxGeometry(w,h,d).rotateZ(angle).translate(x,y,z))
 }
 const teak=0x673323,brass=0xffc651,jade=0x126453
 if(/^Istana.*utama/.test(root.name)){
  for(const side of [-1,1]){
   const x=side*2.29
   for(const y of [1.5,4.61,4.85])beam(x,y,11.94,.42,.105,.46,brass)
   beam(x,4.03,12.02,.055,1.04,.13,brass)
   beam(x-side*.39,4.51,12.01,1.05,.13,.16,teak,-side*.72)
   for(let i=0;i<11;i++){
    const u=side*(2.68+.39*i)
    beam(u,1.86,7.74,.19,.19,.095,brass,Math.PI/4)
   }
  }
 }else if(/^Masjid/.test(root.name)){
  for(const side of [-1,1]){
   for(let j=0;j<9;j++){
    const x=(j-4)*2.88
    beam(x,5.88,side*10.73,2.83,.14,.19,jade)
    for(let k=-2;k<=2;k++)beam(x+k*.51,5.71,side*10.75,.205,.205,.11,brass,Math.PI/4)
   }
  }
 }else if(root.name==='Dermaga'){
  for(let j=0;j<24;j++)beam(0,.172,-7.15+j*.3,4.43,.025,.282,j%3?0xae7044:0x975d37)
  for(const x of [-2.21,2.21])for(const z of [-6.85,-3.6,-.48]){
   beam(x,.66,z,.21,1.15,.21,teak);beam(x,1.25,z,.255,.095,.255,brass)
  }
 }
 for(const [color,geos] of parts){
  const mat=new T.MeshLambertMaterial({color});mat.name=color===brass?'gold':'wood'
  const m=new T.Mesh(mergeGeometries(geos),mat);m.name='Lis dan ukiran';root.add(m)
 }
 root.updateWorldMatrix(true,true)
}
