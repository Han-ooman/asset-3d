const own=new WeakSet()
export function style(obj,look){
 obj.traverse(m=>{
 if(!m.isMesh)return
 m.castShadow=true;m.receiveShadow=true
 if(!own.has(m)){m.material=m.material.clone();own.add(m)}
 if(/^(Baju|Kurung|Lengan|Kerah)/.test(m.name))m.material.color.setHex([0xffffff,0xff9366,0x63e1c3,0xa5a4ff][look[0]])
 if(/^(Samping|Selendang)/.test(m.name))m.material.color.setHex([0xffffff,0xffb649,0x82cafa,0xe786ad][look[1]])
 if(/^(Kopiah|Jilbab)/.test(m.name))m.material.color.setHex([0xffffff,0xfbc96b,0x64cabb,0xdd92ef][look[3]||0])
 if(/^(Tas|Tali)$/.test(m.name))m.visible=!look[2]
 })
 }
