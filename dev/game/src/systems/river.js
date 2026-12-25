import * as T from 'three'
export function movingWater(mat){
 const clock={value:0,sheen:{value:0}}
 mat.onBeforeCompile=s=>{
  s.uniforms.flowTime=clock;s.uniforms.sheenGold=clock.sheen
  s.vertexShader='varying vec2 streamUV;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\n streamUV=position.xz;')
  s.fragmentShader='uniform float flowTime,sheenGold;varying vec2 streamUV;\n'+s.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
  vec2 q=streamUV;
  vec2 sight=normalize(q-cameraPosition.xz);
  float goldLine=exp(-16.*abs(sight.x+.174+.024*sin(3.*q.y+flowTime)));
  diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.27,.125,.15),.8*sheenGold);
  float branch=smoothstep(82.,91.,q.y)*smoothstep(20.,34.,q.x)*(1.-smoothstep(50.,56.,q.x));
  vec2 p=mix(vec2(q.x,q.y+0.19*q.x),vec2(-q.y,q.x-.38*q.y),branch);
  float a=p.x-flowTime*1.85;
  float waves=sin(p.y*3.8+sin(.65*a)+sin(p.y*1.3+.14*a))*.5+.5;
  float crest=pow(waves,10.)*smoothstep(.44,.98,sin(1.05*a+p.y*3.1)+.18*sin(p.y*7.));
  diffuseColor.rgb*=.94+.09*sin(p.y*.87+.23*a);
  diffuseColor.rgb+=vec3(.14,.21,.19)*crest+vec3(1.,.48,.10)*sheenGold*goldLine*(.22+1.7*waves*waves);`)
 }
 return clock
}
