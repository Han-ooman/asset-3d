import * as T from 'three'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
import fs from 'node:fs'
globalThis.FileReader=class{async readAsArrayBuffer(b){this.result=await b.arrayBuffer();this.onloadend()}}
const root=new T.Group(),V=T.Vector3,gold=0xffbe29,blue=0x112543,red=0xd73032,skin=0xb96136,green=0x00755e,wood=0x733c24
let parts=[]
function add(g,c,x=0,y=0,z=0){
 if(g.index)g=g.toNonIndexed()
 g.deleteAttribute('uv');g.translate(x,y,z);g.computeVertexNormals()
 const a=[],color=new T.Color(c)
 for(let i=0;i<g.attributes.position.count;i++)a.push(...color.toArray())
 g.setAttribute('color',new T.Float32BufferAttribute(a,3));parts.push(g)
}
function finish(name,x=0,y=0,z=0){
 const mesh=new T.Mesh(mergeGeometries(parts),new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide}))
 mesh.name=name;mesh.position.set(x,y,z);root.add(mesh);parts=[];return mesh
}
function ball(c,x,y,z,a,b=a,d=a){add(new T.DodecahedronGeometry(1).scale(a,b,d),c,x,y,z)}
function rod(c,a,b,r,t=r){
 let A=new V(...a),B=new V(...b),D=B.clone().sub(A)
 add(new T.CylinderGeometry(t,r,D.length(),8).applyQuaternion(new T.Quaternion().setFromUnitVectors(new V(0,1,0),D.normalize())),c,...A.lerp(B,.5).toArray())
}
function face(c,a,b,d,e){let g=new T.BufferGeometry().setFromPoints([a,b,d,a,d,e].map(p=>new V(...p)));add(g,c)}
for(let s of [-1,1])for(let i=-24;i<24;i++){
 function edge(j){let u=j/24,w=s*.51*(1-u**4),h=.37+.38*u**6,x=u*6.8
 return [[x,-.15+.83*u**6,0],[x,h-.105,w],[x,h-.05,w],[x,h,w],[x,h,0]]}
 let a=edge(i),b=edge(i+1)
 for(let k=0;k<3;k++)face([green,0xfff4ca,gold][k],a[k],b[k],b[k+1],a[k+1])
 if(i>=16||i< -16)face(green,a[3],b[3],b[4],a[4])
 if(i%2===0)ball(gold,a[1][0],a[1][1]-.056,a[1][2]*.89,.083,.067,.022)
}
for(let i=0;i<8;i++){
 let x=(i-3.5)*1.17
 add(new T.BoxGeometry(.31,.07,.82),wood,x,.32,0)
 for(let s of [-1,1]){
 rod(blue,[x,.46,.11*s],[x+.36,.48,.15*s],.128,.097)
 rod(skin,[x+.36,.48,.15*s],[x+.54,.19,.15*s],.082,.055)
 }
}
finish('Bidar')
for(let s of [-1,1]){
 rod(gold,[0,0,0],[0,.61,0],.225,.27)
 rod(red,[0,.32,0],[0,.392,0],.255)
 ball(skin,.05,.848,0,.199,.235,.19)
 ball(blue,.012,.953,0,.215,.164,.205)
 rod(red,[.036,.916,0],[.036,1.006,0],.212)
 rod(red,[-.12,.95,0],[-.38,.88,.04],.04,.066)
 for(let j of [-1,1])ball(blue,.218,.864,j*.081,.019,.023,.019)
 let p=[.34,1.05,s*.35],q=[.17,.43,s*.64],tip=[-.055,-.39,s*1.02]
 for(let j of [-1,1]){
 let elbow=j===1?[.06,.37,s*.48]:[.36,.83,-s*.17],hand=j===1?q:p
 rod(gold,[0,.54,j*s*.18],elbow,.116,.079)
 rod(skin,elbow,hand,.079,.054);ball(skin,...hand,.077)
 }
 rod(wood,p,tip,.031);rod(wood,[.26,1.05,s*.35],[.42,1.05,s*.35],.036)
 add(new T.DodecahedronGeometry(1).scale(.154,.327,.046).rotateX(-s*.44).rotateZ(-.26),0xfff8dd,.009,-.195,s*.93)
 let m=finish('Kayuh'+(s==1?'A':'B'),0,.43,0)
 for(let i=s==1?0:1;i<8;i+=2){let o=i<2?m:m.clone();o.name='Atlet'+(i+1);o.position.x=(i-3.5)*1.17;root.add(o)}
}
fs.writeFileSync('assets/runtime/bidar.glb',Buffer.from(await new GLTFExporter().parseAsync(root,{binary:true})))
