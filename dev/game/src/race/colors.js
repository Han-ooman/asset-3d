export const palette=[0xffbd22,0x2477ea,0xe43e46,0x12ab75,0x9755e6]
export const names=['Emas','Biru','Merah','Hijau','Ungu']
export function repaint(b,index,T){
 if(b.color===index)return
 b.color=index
 const col=new T.Color(palette[index])
 b.o.traverse(m=>{
  if(!m.isMesh)return
  if(!m.userData.original){
   m.geometry=m.geometry.clone()
   m.userData.original=m.geometry.attributes.color.clone()
  }
  const c=m.geometry.attributes.color,a=m.userData.original
  for(let j=0;j<c.count;j++)if(a.getX(j)>.95&&a.getY(j)<.7&&a.getY(j)>.43||a.getX(j)<.01&&a.getY(j)>.14)c.setXYZ(j,col.r,col.g,col.b)
  c.needsUpdate=true
 })
}
