import * as T from 'three'
import roads from './streets.json' with {type:'json'}
export function streets(land){
 for(const [name,polys] of Object.entries(roads)){
  const shapes=polys.map(([outer,...holes])=>{
   const line=p=>p.map(([x,z])=>new T.Vector2(x,-z))
   const shape=new T.Shape(line(outer));shape.holes=holes.map(p=>new T.Path(line(p)));return shape
  })
  const m=new T.Mesh(new T.ShapeGeometry(shapes),new T.MeshLambertMaterial({color:name==='pave'?0xd7c5ac:0xf1d39f,side:T.DoubleSide}))
  m.material.name=name;m.rotation.x=-Math.PI/2;m.position.y=.096;land.add(m)
 }
}
// Replace only the old crest in the shared façade meshes, preserving rails and eaves.
export function emblem(root){
 if(root.getObjectByName('Alwatzikhoebillah'))return
 for(const m of root.children){
  if(!m.isMesh||!['gold','light'].includes(m.material.name))continue
  const g=m.geometry.clone(),a=g.attributes.position,idx=g.index.array,keep=[]
  const point=new T.Vector3()
  for(let i=0;i<idx.length;i+=3){
   const remove=idx.subarray(i,i+3).every(j=>{
    point.fromBufferAttribute(a,j).applyMatrix4(m.matrixWorld)
    return Math.abs(point.x+9)<2.5&&point.z> -23.5&&point.z< -22.5&&point.y>6.75
   })
   if(!remove)keep.push(idx[i],idx[i+1],idx[i+2])
  }
  g.setIndex(keep);m.geometry=g
 }
 const group=new T.Group();group.name='Alwatzikhoebillah'
 root.add(group);group.position.copy(root.worldToLocal(new T.Vector3(-9,7.15,-22.68)))
 group.scale.setScalar(.00635)
 const gold=0xffc634,bronze=0x8e4716,ivory=0xfff9d2
 function relief(name,paths,z,depth,color,bevel=1){
  const geo=new T.ExtrudeGeometry(paths,{depth,curveSegments:9,bevelEnabled:!!bevel,bevelSize:bevel,bevelThickness:bevel,bevelSegments:2})
  const m=new T.Mesh(geo,new T.MeshLambertMaterial({color}));m.name=name;m.position.z=z;group.add(m)
 }
 const poly=pts=>new T.Shape(pts.map(([x,y])=>new T.Vector2(x,316-y)))
 relief('Papan ukir',poly([[-350,558],[0,380],[350,558]]),0,30,bronze)
 relief('Puncak',poly([[-503,560],[0,316],[503,560],[503,634],[0,401],[-503,634]]),3,37,gold,3)
 for(const sign of [-1,1]){
  const path=new T.Shape()
  path.moveTo(sign*40,34)
  const commands='Q132 268 132 188 Q128 138 189 117 Q166 164 203 182 Q240 224 180 254 Q201 207 172 205 Q155 239 176 272 Q270 312 240 153 Q225 91 299 76 Q244 151 331 203 L296 224 Q284 304 350 387 Q401 436 402 372 Q363 405 364 362 L421 338 Q462 449 372 454 Q324 452 272 357 Q206 282 148 318 Q110 266 44 300'.match(/[LQ][^LQ]+/g)
  for(const op of commands){
   const v=op.slice(1).trim().split(/ +/).map(Number).map((n,i)=>i%2?316-n:n*sign)
   if(op[0]==='Q')path.quadraticCurveTo(...v);else path.lineTo(...v)
  }
  path.closePath()
  relief('Sulur '+sign,path,10,29,gold,1.7)
 }
 relief('Tangkai',poly([[-42,393],[-42,204],[0,171],[42,204],[42,393]]),4,43,gold)
 relief('Tatah',poly([[-24,372],[-24,227],[0,209],[24,227],[24,372]]),47,5,bronze)
 const rays=Array.from({length:32},(_,i)=>{const r=i%2?55:101;return [Math.cos(i*Math.PI/16)*r,105+Math.sin(i*Math.PI/16)*r]})
 relief('Matahari',poly(rays),7,39,gold,1.7)
 const disk=new T.Shape();disk.absarc(0,211,54,0,Math.PI*2,false)
 relief('Medali',disk,44,12,0xffdf66)
 // Raised strokes: each glyph has real side faces.
 const letters={A:'0602204246 0343',L:'000646',W:'0016233640',T:'0040 2026',Z:'00400646',I:'0040 2026 0646',K:'0006 400346',H:'0006 4046 0343',O:'103041453616050110',E:'40000646 0333',B:'0600304142330344453606',9:'06364541301001021343'}
 function label(word,y,size,z,c){
  const strokes=[]
  Array.from(word).forEach((ch,i)=>{
   for(const line of letters[ch].split(' '))for(let k=2;k<line.length;k+=2){
    let x=(i-(word.length-1)/2)*6+Number(line[k-2])-2,h=Number(line[k-1]),dx=Number(line[k])-Number(line[k-2]),dy=Number(line[k+1])-h
    const f=.44/Math.hypot(dx,dy)
    strokes.push(poly([[-1,-1],[-1,1],[1,1],[1,-1]].map(([a,b])=>[(x+(a+1)*dx/2+f*(a*dx-b*dy))*size,y+(h+(a+1)*dy/2+f*(a*dy+b*dx))*size])))
   }
  })
  relief(word,strokes,z,6,c,0)
 }
 label('9',72,11,56,0x321a0b)
 label('ALWATZIKHOEBILLAH',519,4.65,30,ivory)
 return group
}
export function hall(g,box){
 const wood=0x492218,brass=0xd5a44e
 // Fluted timber backdrop with a pointed niche and brass inlay.
 for(let i=-12;i<=12;i++)box(g,i*.3,-9.68,2.05,.287,.14,4.1,i%2?wood:0x53281a)
 for(const s of [-1,1]){
  for(let i=0;i<3;i++)box(g,s*(1.5+i*.115),-9.5,1.38,.094,.22,2.76,i===1?wood:brass)
  for(let j=0;j<2;j++){
   const m=box(g,s*.81,-9.49,3.15+j*.18,1.91,.2,.095,brass);m.rotation.z=-s*.54
  }
  for(let i=0;i<5;i++)box(g,s*2.74,-9.52,.45+i*.7,.29,.16,.29,brass).rotation.z=.785
 }
 for(let i=-11;i<=11;i++)box(g,i*.31,-8.01,.061,.304,2.89,.038,i%2?0x885134:0x76432a)
 for(let x of [-1.1,1.1])box(g,x,-9.41,1.31,.1,.18,2.62,brass)
 const face=box(g,-2.73,-9.32,2.92,0,0,0,0xffebbe,new T.CylinderGeometry(.4,.4,.12,24));face.rotation.x=Math.PI/2
 box(g,-2.73,-9.21,3.04,.033,.03,.26,wood)
 box(g,-2.62,-9.21,2.92,.24,.03,.038,wood)
}
