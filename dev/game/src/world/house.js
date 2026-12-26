import * as T from 'three'
export function makeHouse(type=0){
 const root=new T.Group(),walls=[],wood=0x914929,honey=0xc37841,cream=0xffedc5,teal=[0x267a71,0x99434c,0x335480][type],gold=0xfcb741,navy=0x244657
 const mat=new Map()
 function part(name,x,z,y,w,d,h,c,geo){
  if(!mat.has(c))mat.set(c,new T.MeshLambertMaterial({color:c,flatShading:true}))
  const m=new T.Mesh(geo||new T.BoxGeometry(w,h,d),mat.get(c));m.name=name;m.position.set(x,y,-z);root.add(m);return m
 }
 function block(n,x,z,h,w,d,c){
  walls.push([x,z,w/2+.28,d/2+.28]);return part(n,x,z,h/2,w,d,h,c)
 }
 function pot(x,z){
  block('Pot',x,z,.55,.52,.52,0xb85635)
  for(let j=0;j<5;j++)part('Daun',x+.23*Math.cos(j*2),z+.23*Math.sin(j*2),.88,0,0,0,j%2?0x3d9754:0x78b74d,new T.IcosahedronGeometry(.32)).scale.y=1.6
 }
 for(let i=0;i<24;i++)part('Papan lantai',0,-5.75+i*.5,.02,16,.49,.14,[0xd9a06c,0xd49a66,0xd09968][i%3])
 part('Dinding belakang',0,6,1.9,16,.19,3.8,cream)
 for(let s of [-1,1]){
  part('Dinding samping',s*8,0,1.45,.16,12,2.9,cream)
  part('Lis dinding',s*8,0,2.94,.22,12,.15,wood)
  part('Teras',s*4.55,-6,.38,6.9,.17,.72,wood)
  for(let x of [1.14,7.95])part('Tiang',x*s,-6,1.45,.17,.17,2.9,wood)
  for(let j=0;j<8;j++)part('Kisi',s*(1.8+j*.78),-6,.35,.085,.22,.6,gold)
 }
 for(let x of [-5.8,-2.2,1.7,5.8]){
  part('Bingkai',x,5.84,2.1,2.45,.18,2.44,wood)
  for(let i of [-1,1])for(let j of [-1,1])part('Kaca',x+i*.55,5.72,2.1+j*.53,1,.08,.96,0x98d5dc)
  part('Ambang',x,5.65,.88,2.66,.38,.12,honey)
 }
 for(let x of [-6.9,-3])block('Sekat kamar',x,1.35,1.65,x===-3?1.8:2.2,.19,wood)
 block('Sekat kamar',-2.16,3.7,2.55,.16,4.7,honey)
 block('Dipan',-5.62,4,.52,3.12,3.41,wood)
 part('Kasur',-5.62,4,.66,3.1,3.4,.26,cream)
 part('Selimut',-5.62,3.36,.84,3.16,2.04,.17,teal)
 for(let i=0;i<4;i++)part('Sulam',-5.62,2.5+i*.13,.935,3.14,.05,.025,gold)
 for(let x of [-6.34,-4.9])part('Bantal',x,5.08,.94,1.2,.7,.33,0xfff9e8)
 block('Lemari',-2.95,4.95,2.44,1.24,1.25,wood)
 for(let x of [-3.25,-2.65])part('Daun lemari',x,4.27,1.25,.54,.09,2.16,honey)
 if(type===2){
  block('Rak buku',-7.1,-2,1.7,.76,4,wood)
  for(let j=0;j<13;j++)part('Buku',-6.68,-3.7+j*.27,1.25,.15,.21,.65,[gold,teal,cream][j%3])
  part('Tikar anyam',-3.8,-2,.13,4.9,4,.04,teal)
  block('Meja lesehan',-3.9,-2,.4,2.4,1.1,honey)
  for(let j of [-1,1])for(let x of [-4.62,-3.17])block('Bantal duduk',x,-2+j*1.19,.25,1,.86,gold)
 }else{
 block('Sofa',-5.8,-2,.56,1.72,4,teal)
 part('Sandaran',-6.5,-2,.89,.4,4,1,teal)
 for(let i=-1;i<2;i++)part('Bantal sofa',-6.12,-2+i*1.26,.98,.46,1.14,.8,i?0xffb64d:cream).rotation.z=.21
 part('Tikar',-3.8,-2,.112,4.6,4.3,.03,0x9c3b35)
 for(let x of [-5.8,-1.8])part('Corak',x,-2,.134,.1,4.27,.02,gold)
 block('Meja tamu',-3.45,-2,.59,1.28,2.4,honey)
 for(let z of [-2.45,-1.6])part('Cangkir',-3.4,z,.71,0,0,0,cream,new T.CylinderGeometry(.15,.11,.24,10))
 }
 block('Meja dapur',4.5,5.18,1.03,6,.99,teal)
 part('Permukaan dapur',4.5,5.18,1.09,6.1,1.12,.14,cream)
 part('Bak cuci',2.6,5.18,1.18,1.4,.72,.05,navy)
 for(let x of [5.5,6.46])part('Tungku',x,5.18,1.2,0,0,0,navy,new T.CylinderGeometry(.36,.36,.1,12))
 block('Meja makan',4.55,1.48,.93,3.3,1.65,wood)
 for(let x of [3.6,5.5])for(let s of [-1,1]){
  block('Kursi',x,1.48+s*1.41,.57,.82,.76,honey)
  part('Sandaran kursi',x,1.48+s*1.76,.95,.82,.1,.84,wood)
  part('Piring',x,1.48+s*.44,.97,0,0,0,cream,new T.CylinderGeometry(.31,.28,.06,12))
 }
 for(let [x,z] of [[7,3],[-7,-4.9],[.1,5],[7,-5]])pot(x,z)
 part('Permadani',4.1,-3.2,.118,4.3,2.83,.04,navy)
 for(let i=-2;i<=2;i++)part('Motif songket',4.1+i*.74,-3.2,.15,.44,.44,.03,gold).rotation.y=.785
 if(type===1){
  block('Meja tulis',4.4,-4.65,.93,3.45,.85,honey)
  block('Bangku',4.4,-3.7,.54,1,.62,wood)
  part('Buku terbuka',4.4,-4.65,.98,.85,.55,.05,cream)
  root.scale.x=-1
  for(const wall of walls)wall[0]*=-1
 }
 for(let x of [3.6,5.5])for(let s of [-1,1])part('Nasi',x,1.48+s*.44,1.04,0,0,0,0xfff5d6,new T.SphereGeometry(.19,8,6)).scale.y=.6
 return {root,sign:type===1?-1:1,valid:(x,z)=>Math.abs(x)<7.55&&Math.abs(z)<5.64&&!walls.some(([a,b,w,d])=>Math.abs(x-a)<w&&Math.abs(z-b)<d)}
}
