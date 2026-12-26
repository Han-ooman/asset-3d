import {talk} from './talk.js'
export async function request(payload,deadline=6000){
 const ctrl=new AbortController(),timeout=setTimeout(()=>ctrl.abort(),deadline)
 try{
  const res=await fetch('/api/duo',{method:'POST',headers:{'Content-Type':'application/json'},cache:'no-store',body:JSON.stringify(payload),signal:ctrl.signal})
  const data=await res.json()
  if(!res.ok||data.error)throw Object.assign(new Error(data.error||'Server tidak tersedia.'),{status:res.status})
  return data
 }finally{clearTimeout(timeout)}
}
export function duo(open,resume,getPosition,receive,remove,begin,end,tip){
 const $=id=>document.getElementById(id)
 let chat
 let session=null,timer=null,peer=null,latency=0,pending=false,info=''
 function update(msg){
  info=msg
  const chip=$('onlineChip')
  chip.hidden=!session&&!msg
  chip.onclick=panel
  chip.textContent=msg
  chip.dataset.connected=peer?'yes':'no'
  const status=$('duoStatus');if(status)status.textContent=msg
 }
 function position(){
  const {username,...p}=getPosition()
  return {...p,x:+p.x.toFixed(3),y:+p.y.toFixed(3),z:+p.z.toFixed(3),rot:+p.rot.toFixed(3)}
 }
 function close(){
  chat?.destroy();chat=null
  const prev=session;session=null;peer=null;clearTimeout(timer);remove();end();update('')
  if(prev)request({...prev,op:'leave'}).catch(()=>{})
 }
 async function sync(s){
  if(s!==session)return
  const start=performance.now(),pos=position()
  let delay=500
  try{
   const reply=await request({...s,op:'sync',pos,signal:chat?.signal()},Math.min(6000,Math.max(2000,latency*5)))
   if(s!==session)return
   const rtt=performance.now()-start
   s.jitter=.8*(s.jitter||0)+.2*Math.abs(rtt-(latency||rtt))
   latency=Math.round(latency ? .78*latency+.22*rtt:rtt)
   s.failures=0
   if(reply.waiting&&!s.notified)tip('Teman menunggu di Bidar. Daftar di halaman keraton!')
   s.notified=reply.waiting
   if(reply.peer){
    chat?.receive(reply.peer.signal)
    if(!peer)tip('Teman sudah terhubung. Bergerak beberapa langkah untuk saling melihat.')
    peer=reply.peer
    receive({...peer,id:'duo',sample:reply.sample,lag:latency,jitter:s.jitter})
    const d=Math.hypot(peer.x-pos.x,peer.z-pos.z)
    const where=peer.room!==pos.room?'Beda area':d<.8?'Geser sedikit':Math.round(d)+' m'
    update(reply.waiting?'Bidar · Menunggu kamu':'2/2 · '+where+' · '+latency+' ms')
    delay=Math.min(700,Math.max(225,latency+35+s.jitter))
   }else{
    chat?.receive(null)
    peer=null;remove();update('1/2 · '+s.code);delay=1400
   }
  }catch(e){
   if(s!==session)return
   chat?.reset();if(e.status===410){chat?.destroy();chat=null;peer=null;remove();session=null;end();update('Ruang ditutup');return}
   update('Menyambung ulang…');s.failures=(s.failures||0)+1;delay=performance.now()-start+Math.min(2200,220*2**Math.min(4,s.failures-1))
  }
  timer=setTimeout(()=>sync(s),Math.max(35,delay-(performance.now()-start)))
 }
 async function connect(op,code){
  if(pending||session)return
  const target=$('duoStatus')
  if(op==='join'&&!/^[A-Z2-9]{8}$/.test(code)){target.textContent='Masukkan kode 8 karakter.';return}
  pending=true;target.textContent='Menghubungkan…'
  try{
   const result=await request({op,code})
   if(!result.token)throw Error()
   if(!target.isConnected){request({...result,op:'leave'}).catch(()=>{});return}
    chat?.destroy();chat=talk(result.side,payload=>request({...result,...payload,op:'public'}),()=>getPosition().username);begin();latency=0;session=result;update('1/2 · '+result.code);panel();sync(result)
  }catch(e){target.textContent=e.status?e.message:'Server belum terjangkau. Coba lagi lewat situs live atau aplikasi.'}
  finally{pending=false}
 }
 function panel(){
  open('Main berdua','','Kembali ke peta',resume,session?'Keluar ruang':'',()=>{close();resume()})
  const b=$('body')
  b.innerHTML='<div class="duo"><div id="duoStatus" role="status"></div></div>'
  const el=b.firstElementChild
  if(!session){
   el.insertAdjacentHTML('afterbegin','<p>Beda jaringan bisa. Pemain pertama membuat ruang, lalu mengirim kode ke pemain kedua.</p><button id="newRoom">Buat ruang</button><div class="duoRow"><input id="duoInput" maxlength="9" autocomplete="off" spellcheck="false" placeholder="Kode ruang" aria-label="Kode ruang"><button id="joinRoom">Masuk</button></div><div class="note">Posisi game, arah, jenis karakter dan status sepeda dibagikan lewat server. Username dibagikan saat mendaftar Bidar. PIN tetap di perangkat. Voice satu ruang otomatis tersambung dengan mic mati. Koneksi WebRTC dapat memperlihatkan IP ke teman dan layanan STUN Google. Teman bisa merekam suara. Mode lokal terputus saat terhubung.</div>')
   $('newRoom').onclick=()=>connect('create')
   $('joinRoom').onclick=()=>connect('join',$('duoInput').value.toUpperCase().replace(/[ -]/g,''))
  }else{
   el.insertAdjacentHTML('afterbegin','<div class="note">KODE RUANG · MAKSIMAL 2 PEMAIN</div><strong id="roomKey"></strong><button id="copyKey">Salin kode</button><p>Bagikan hanya kepada teman. Kembali ke peta dan temui teman di alun-alun. Titik hijau muncul dalam radius 18 m.</p>')
   $('roomKey').textContent=session.code
   $('copyKey').onclick=async()=>{try{await navigator.clipboard.writeText(session.code);$('copyKey').textContent='Tersalin'}catch{$('copyKey').textContent='Pilih kode di atas'}}
   $('duoStatus').textContent=info
  }
 }
 return {panel,close,race:payload=>session?request({...session,op:'race',...payload}):Promise.reject(new Error('Ruang terputus')),active:()=>!!session}
}
