import * as T from 'three'
import roads from './streets.json'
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
export function emblem(land){
 const c=document.createElement('canvas');c.width=1024;c.height=640
 const a=c.getContext('2d')
 a.translate(512,0);a.lineJoin='round'
 function fill(path,col='#ffda38'){a.fillStyle=col;a.strokeStyle='#60361b';a.lineWidth=7;a.stroke(path);a.fill(path)}
 fill(new Path2D('M-503 560 L0 316 503 560 503 634 0 401 -503 634Z'))
 fill(new Path2D('M-340 559 L0 389 340 559Z'),'#dba423')
 for(const s of [-1,1]){
  a.save();a.scale(s,1)
  fill(new Path2D('M44 282 Q132 268 132 188 Q128 138 189 117 Q166 164 203 182 Q240 224 180 254 Q201 207 172 205 Q155 239 176 272 Q270 312 240 153 Q225 91 299 76 Q244 151 331 203 L296 224 Q284 304 350 387 Q401 436 402 372 Q363 405 364 362 L421 338 Q462 449 372 454 Q324 452 272 357 Q206 282 148 318 Q110 266 44 300Z'))
  a.restore()
 }
 fill(new Path2D('M-40 393V222L0 201 40 222V393Z'))
 a.fillStyle='#785226';a.fillRect(-24,236,48,140)
 let star=new Path2D()
 for(let i=0;i<32;i++){let r=i%2?53:101;star.lineTo(Math.cos(i*Math.PI/16)*r,105+Math.sin(i*Math.PI/16)*r)}star.closePath();fill(star)
 a.textAlign='center';a.font='900 79px Georgia';a.fillStyle='#281b12';a.fillText('9',0,130)
 a.font='bold 44px Georgia';a.lineWidth=4;a.strokeText('ALWATZIKHOEBILLAH',0,548,560);a.fillStyle='#fffae4';a.fillText('ALWATZIKHOEBILLAH',0,548,560)
 let map=new T.CanvasTexture(c);map.colorSpace=T.SRGBColorSpace
 const o=new T.Mesh(new T.PlaneGeometry(6.35,3.97),new T.MeshBasicMaterial({map,alphaTest:.35}))
 o.position.set(-9,7.64,-21.27);land.add(o);return o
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
