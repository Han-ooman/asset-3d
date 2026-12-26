const drawings={
 fish:'<path fill="#ffac40" d="M22 32 4 17v30zm5-10 6-14 13 13-6 22-9 10-5-13z"/><path fill="#39bba8" d="M14 32Q36 2 61 32 37 60 14 32"/><path fill="#106c70" d="M14 32Q36 2 61 32L38 25Z"/><path fill="#fff0c0" d="M14 32Q37 60 61 32L38 38Z"/><path fill="#f98735" d="m37 32-12 2 5 7z"/><circle cx="48" cy="29" r="5" fill="#fff"/><circle cx="49" cy="29" r="3" fill="#153337"/>',
 rod:'<path d="M12 53Q32 9 52 10" fill="none" stroke="#ffbb46" stroke-width="5"/><path d="M52 10v31q0 9-8 4l-1-5" stroke="#f9edc2" fill="none" stroke-width="2"/><path stroke="#bf613c" stroke-width="8" d="M9 57l10-19"/><circle cx="24" cy="43" r="9" fill="#16ae97" stroke="#ffe993" stroke-width="4"/><circle cx="24" cy="43" r="3" fill="#123637"/>',
 hook:'<path d="M36 15v28a13 13 0 1 1-26 0v-9l7 7" stroke="#cee6df" stroke-width="5" fill="none"/><circle cx="36" cy="11" r="6" stroke="#ffbc39" stroke-width="4" fill="none"/>',
 float:'<path stroke="#ffbc39" stroke-width="4" d="M32 3v54"/><ellipse cx="32" cy="32" rx="13" ry="19" fill="#fff7dc"/><path d="M19 32a13 19 0 0 1 26 0" fill="#ff6037"/><path d="M19 32h26" stroke="#ffbd32" stroke-width="4"/>',
 stamp:'<path fill="#e79730" d="M18 29 9 57l13-4 7 8 5-24 9 24 5-9 10 3-12-27Z"/><circle cx="32" cy="26" r="21" fill="#ffcd58"/><circle cx="32" cy="26" r="16" fill="#11635b"/><path fill="#ffe699" d="m32 12 4 9 10 4-10 4-4 11-4-11-10-4 10-4Z"/>',
 all:'<path fill="currentColor" d="M7 7h22v22H7zm28 0h22v22H35zM7 35h22v22H7zm28 0h22v22H35z"/>',
 bucket:'<path d="M12 23C12-2 52-2 52 23" stroke="#ffdc82" fill="none" stroke-width="4"/><path fill="#1ea795" d="M8 20h48l-7 36H15Z"/><path fill="#08746d" d="M36 20h20l-7 36H26Z"/><path stroke="#ffcd62" stroke-width="6" d="M6 21h52M14 54h36"/>'
}
const icon=k=>'<svg aria-hidden="true" viewBox="0 0 64 64">'+drawings[k]+'</svg>'
export function inventoryItems(e,stamps){
 const weights=e.weights||[]
 const list=weights.map((g,i)=>({kind:'fish',pic:'fish',name:'Ikan sungai',badge:g+' g',desc:'Tangkapan ke-'+(e.count-i)+' di tepian Sungai Sambas.',info:g+' gram'}))
 const old=e.count-weights.length
 if(old>0)list.push({kind:'fish',pic:'bucket',name:'Tangkapan lama',badge:'×'+old,desc:'Ikan sebelum pembaruan Ember. Berat masing-masing belum tercatat.',info:old+' ikan · '+(e.grams-weights.reduce((a,b)=>a+b,0))+' g'})
 for(const [pic,name,desc] of [['rod','Joran','Gunakan di kursi pancing dekat bangku Senja.'],['hook','Kail','Tarik saat tanda STRIKE muncul untuk mengait ikan.'],['float','Pelampung','Perhatikan gerakan pelampung saat ikan menyambar.']])
  list.push({pic,name,desc,kind:'rod',badge:'×1',info:'Terpasang otomatis'})
 for(const person of stamps)list.push({kind:'stamp',pic:'stamp',name:'Cap '+person,info:'Terkumpul',desc:'Kenang-kenangan dari perjalananmu di Sambas.',badge:person})
 return list
}
export function inventory(root,e,stamps){
 const items=inventoryItems(e,stamps)
 let tab='all',page=0
 root.innerHTML=`<div class="filters"></div><div class="bagStats"></div><div class="bagSplit"><div><div class="slots"></div><div class="pages"><button aria-label="Sebelumnya">‹</button><span></span><button aria-label="Berikutnya">›</button></div></div><div class="itemInfo" aria-live="polite"></div></div>`
 const get=k=>root.querySelector('.'+k),tabs=get('filters'),slots=get('slots'),pages=get('pages'),detail=get('itemInfo')
 get('bagStats').textContent=e.count+' ikan   ·   '+(e.grams/1000).toLocaleString('id-ID')+' kg   ·   Rekor '+e.best+' g   ·   Terakhir '+e.last+' g'
 const button=(parent,k,text,fn)=>{
  const b=document.createElement('button');b.innerHTML=icon(k)+'<span></span>';b.lastChild.textContent=text;b.onclick=fn;parent.append(b);return b
 }
 for(const [k,name] of [['all','Semua'],['fish','Ikan'],['rod','Alat'],['stamp','Cap']]){
  const b=button(tabs,k,name,()=>{tab=k;page=0;paint()});b.dataset.kind=k
 }
 function select(item,b){
  for(const slot of slots.children)if(slot.tagName==='BUTTON')slot.setAttribute('aria-pressed',slot===b)
  detail.innerHTML=icon(item.pic)+'<strong></strong><small></small><div></div>'
  detail.children[1].textContent=item.name
  detail.children[2].textContent=item.info
  detail.lastChild.textContent=item.desc
 }
 function paint(){
  for(const b of tabs.children)b.setAttribute('aria-pressed',b.dataset.kind===tab)
  const rows=items.filter(i=>tab==='all'||tab===i.kind),count=Math.ceil(rows.length/9)
  slots.replaceChildren()
  for(const item of rows.slice(page*9,page*9+9)){
   const b=button(slots,item.pic,item.badge,()=>select(item,b))
   b.setAttribute('aria-label',item.name+' '+item.badge)
   if(slots.children.length===1)select(item,b)
  }
  while(slots.children.length<9)slots.append(document.createElement('i'))
  if(!rows.length)select(tab==='fish'?{pic:'bucket',name:'Belum ada ikan',info:'Ember kosong',desc:'Cari kursi pancing di sebelah kiri titian utama Keraton.'}:{pic:'stamp',name:'Belum ada cap',info:'Jelajah Sambas',desc:'Sapa warga untuk mengumpulkan cap.'})
  pages.hidden=count<2
  pages.children[1].textContent=(page+1)+' / '+count
  pages.firstChild.disabled=page===0;pages.lastChild.disabled=page+1>=count
 }
 pages.firstChild.onclick=()=>{page--;paint()}
 pages.lastChild.onclick=()=>{page++;paint()}
 paint()
}
