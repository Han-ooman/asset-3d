// Only ICE/SDP goes through room sync. Messages and audio stay on WebRTC.
export function talk(side){
 const host=document.createElement('div')
 const room=document.getElementById('onlineChip')
 room.after(host)
 host.style.padding='0'
 const root=host.attachShadow({mode:'open'})
 root.innerHTML=`<style>
 :host{position:relative;z-index:40;font:14px system-ui;color:#fff;pointer-events:auto}
 button,input{font:inherit;border:none;border-radius:16px;padding:9px 12px;cursor:pointer;background:#15574f;color:white}
 button:disabled{opacity:.5}button:hover{filter:brightness(1.2)}
 section{position:fixed;box-sizing:border-box;overscroll-behavior:contain;touch-action:pan-y;background:#092f32f5;border:1px solid #52837a;border-radius:19px;padding:14px;width:min(324px,calc(100vw - 24px));max-height:calc(100dvh - 24px);overflow:auto;box-shadow:0 8px 30px #0004}
 header,form,footer{display:flex;align-items:center;gap:6px;justify-content:space-between}
 b{color:#ffdc89}input{width:0;flex:1;background:white;color:#123;cursor:text;font-size:16px}
 p{line-height:1.45;font-size:13px}#log{max-height:20dvh;overflow:auto;overflow-wrap:anywhere;user-select:text}
 #log div{margin:6px 0;background:#17524f;border-radius:12px;padding:7px}
 footer{margin-top:10px;flex-wrap:wrap}#join,#send{background:#ffcf70;color:#213b34}
 .hot{background:#b63242}#chip{padding:8px 13px;font-weight:600;box-shadow:0 3px 12px #0003}
 </style>
 <button id="chip">Chat</button>
 <section hidden><header><b>Ruang berdua</b><button id="hide" aria-label="Minimalkan">−</button></header>
 <article><p>Chat dan suara bersifat opsional. Koneksi langsung WebRTC dapat memperlihatkan alamat IP ke teman dan layanan STUN Google. Data koneksi sementara melewati server game. Pesan dan suara dikirim langsung ke teman satu ruang. Game tidak merekam suara atau menyimpan riwayat di server. Teman bisa merekam atau menyalin percakapan.</p>
 <p>Mic awalnya mati. Keluar chat untuk mencabut persetujuan dan menghapus pesan di layar ini.</p>
 <button id="join">Setuju &amp; gabung</button> <button id="no">Tolak</button></article>
 <aside hidden><p id="status"></p><div id="log" role="log"></div>
 <form><input maxlength="240" placeholder="Tulis pesan…" aria-label="Pesan" autocomplete="off" required><button id="send">Kirim</button></form>
 <footer><button id="mic">Mic mati</button><button id="sound">Dengar ✓</button><button id="exit">Keluar</button></footer>
 <p id="note" role="status"></p></aside></section>`
 const q=s=>root.querySelector(s),chip=q('#chip'),panel=q('section'),mic=q('#mic'),audio=new Audio()
 audio.autoplay=true
 let signal,remote,pc,channel,sender,track,pending=0,unread=0,timeout
 function label(){
  chip.textContent=(track?'● Mic aktif · ':'')+'Chat'+(unread?' · '+unread:'')
  chip.classList.toggle('hot',!!track)
  mic.textContent=track?'Matikan mic':'Mic mati'
  mic.classList.toggle('hot',!!track)
 }
 function layout(){
  if(panel.hidden)return
  const rect=room.parentElement.getBoundingClientRect()
  const beside=rect.right+12+324+12<=innerWidth
  const top=beside?Math.min(rect.top,innerHeight*.19):room.getBoundingClientRect().bottom+8
  for(const id of ['clock','money']){
   const el=document.getElementById(id)
   if(el)el.style.visibility=beside?'':'hidden'
  }
  panel.style.left=(beside?rect.right+12:12)+'px'
  panel.style.top=top+'px'
  panel.style.maxHeight='calc(100dvh - '+(top+12)+'px)'
 }
 const observer=new ResizeObserver(layout)
 observer.observe(room.parentElement)
 window.addEventListener('resize',layout)
 function show(open){
  if(!open)for(const id of ['clock','money']){
   const el=document.getElementById(id)
   if(el)el.style.visibility=''
  }
  panel.hidden=!open
  chip.hidden=open
  if(open)unread=0
  label()
  layout()
 }
 chip.onclick=()=>show(true)
 q('#hide').onclick=q('#no').onclick=()=>show(false)
 host.onkeydown=e=>{e.stopPropagation();if(e.key==='Escape')show(false)}
 function mute(){
  pending++
  track?.stop();track=null
  sender?.replaceTrack(null).catch(()=>{})
  label()
 }
 function reset(){
  clearTimeout(timeout);mute()
  const old=pc
  signal=remote=pc=sender=channel=null
  old?.close();audio.srcObject=null
  q('article').hidden=false;q('aside').hidden=true
  q('#log').replaceChildren();q('input').value='';q('#note').textContent=''
  unread=0;show(false)
 }
 q('#exit').onclick=reset
 function fail(){reset();chip.textContent='Chat terputus · Ulangi'}
 function line(who,msg){
  const log=q('#log'),row=document.createElement('div')
  row.textContent=who+' · '+msg
  log.append(row);if(log.childElementCount>50)log.firstChild.remove()
  log.scrollTop=log.scrollHeight
  if(panel.hidden){unread++;label()}
 }
 q('form').onsubmit=e=>{
  e.preventDefault()
  const field=q('input'),msg=field.value.trim()
  if(msg&&channel?.readyState==='open'&&channel.bufferedAmount<16384){
   channel.send(msg);line('Aku',msg);field.value=''
  }
 }
 function bind(c){
  channel=c
  c.onopen=()=>{
   if(channel!==c)return
   clearTimeout(timeout)
   q('#status').textContent='Terhubung · 2 pemain'
   mic.disabled=q('#send').disabled=false
  }
  c.onclose=()=>{if(channel===c)fail()}
  c.onmessage=e=>{if(channel===c&&typeof e.data==='string')line('Teman',e.data.slice(0,240))}
 }
 function play(){audio.play().catch(()=>{if(pc)q('#note').textContent='Ketuk Dengar untuk memutar suara.'})}
 q('#sound').onclick=()=>{
  audio.muted=audio.paused?false:!audio.muted
  if(audio.srcObject&&!audio.muted)play()
  q('#sound').textContent=audio.muted?'Dengar ×':'Dengar ✓'
 }
 mic.onclick=async()=>{
  if(track){mute();q('#note').textContent='';return}
  if(!confirm('Aktifkan open mic? Suara di sekitarmu akan terdengar oleh teman satu ruang hingga mic dimatikan, tab disembunyikan, atau koneksi berakhir.'))return
  const id=++pending
  q('#note').textContent='Menunggu izin mikrofon…'
  try{
   const stream=await navigator.mediaDevices.getUserMedia({audio:{echoCancellation:true,noiseSuppression:true}})
   const t=stream.getAudioTracks()[0]
   if(id!==pending||document.hidden||channel?.readyState!=='open'){t.stop();return}
   track=t;t.onended=()=>{if(track===t)mute()};label()
   await sender.replaceTrack(t)
   if(id===pending)q('#note').textContent=''
  }catch{if(id===pending){mute();q('#note').textContent='Mic tidak tersedia. Periksa izin mikrofon di browser.'}}
 }
 q('#join').onclick=()=>{
  if(!window.RTCPeerConnection){show(false);chip.textContent='WebRTC tidak tersedia';return}
  signal={id:crypto.randomUUID()}
  q('article').hidden=true;q('aside').hidden=false
  mic.disabled=q('#send').disabled=true
  q('#status').textContent='Menunggu persetujuan teman…'
 }
 async function receive(s){
  if(!signal)return
  if(!s||remote&&remote!==s.id){if(remote)fail();return}
  if(s.to&&s.to!==signal.id){if(remote)fail();return}
  try{
   if(!remote){
    remote=s.id;signal.to=s.id
    q('#status').textContent='Menghubungkan…'
    timeout=setTimeout(fail,30000)
    const conn=pc=new RTCPeerConnection({iceServers:[{urls:'stun:stun.l.google.com:19302'}]})
    conn.onconnectionstatechange=()=>{if(pc===conn&&['failed','disconnected'].includes(conn.connectionState))fail()}
    conn.ontrack=e=>{if(pc===conn){audio.srcObject=new MediaStream([e.track]);play()}}
    conn.onicecandidate=e=>{if(!e.candidate&&pc===conn)signal.sdp=conn.localDescription.sdp}
    if(side==='a'){
     sender=conn.addTransceiver('audio',{direction:'sendrecv'}).sender
     bind(conn.createDataChannel('chat'))
     await conn.setLocalDescription(await conn.createOffer())
    }else conn.ondatachannel=e=>{if(pc===conn)bind(e.channel)}
   }
   if(s.sdp&&s.to===signal.id&&!pc.remoteDescription){
    const conn=pc
    await conn.setRemoteDescription({type:side==='a'?'answer':'offer',sdp:s.sdp})
    if(pc!==conn)return
    if(side==='b'){
     const trans=conn.getTransceivers()[0]
     trans.direction='sendrecv';sender=trans.sender
     await conn.setLocalDescription(await conn.createAnswer())
    }
   }
  }catch{if(signal?.to===s.id)fail()}
 }
 function background(){if(document.hidden){mute();q('#note').textContent=''}}
 document.addEventListener('visibilitychange',background)
 window.addEventListener('pagehide',reset)
 return {receive,signal:()=>signal&&(channel?.readyState==='open'?{id:signal.id,to:remote}:signal),reset,
 destroy(){observer.disconnect();window.removeEventListener("resize",layout);reset();host.remove();document.removeEventListener('visibilitychange',background);window.removeEventListener('pagehide',reset)}}
}
