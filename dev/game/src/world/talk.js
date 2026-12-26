// Only ICE/SDP goes through room sync. Public text uses the server independently.
export function talk(side,exchange,username){
 const host=document.createElement('div')
 const room=document.getElementById('onlineChip')
 room.after(host)
 host.style.cssText='position:fixed;padding:0;width:0;height:0'
 const root=host.attachShadow({mode:'open'})
 root.innerHTML=`<style>
 :host{position:relative;z-index:40;font:14px system-ui;color:#fff;pointer-events:auto}
 button,input{font:inherit;border:none;border-radius:16px;padding:9px 12px;cursor:pointer;background:#15574f;color:white}
 button:disabled{opacity:.5}button:hover{filter:brightness(1.2)}
 section{position:fixed;box-sizing:border-box;overscroll-behavior:contain;touch-action:pan-y;background:#092f32f5;border:1px solid #52837a;border-radius:19px;padding:14px;width:min(324px,calc(100vw - 24px));max-height:calc(100dvh - 24px);overflow:auto;box-shadow:0 8px 30px #0004}
 header,form,footer{display:flex;align-items:center;gap:6px;justify-content:space-between}
 b{color:#ffdc89}input{width:0;flex:1;background:white;color:#123;cursor:text;font-size:16px}
 p{line-height:1.45;font-size:13px}#log{max-height:min(14dvh,108px);overflow:auto;overflow-wrap:anywhere;user-select:text}
 #log div{margin:6px 0;background:#17524f;border-radius:12px;padding:7px}
 footer{margin-top:10px;flex-wrap:wrap}#join,#send{background:#ffcf70;color:#213b34}
 .hot{background:#b63242}[hidden]{display:none!important}
 .icon{display:grid;place-items:center;width:38px;height:38px;padding:0;border-radius:50%}
 svg{width:21px;height:21px;fill:none;stroke:currentColor;stroke-width:1.9;stroke-linecap:round}
 .hot .slash{display:none}
 header{margin-bottom:6px;position:sticky;top:0;z-index:1;background:#092f32}small{display:block;color:#c1ddd6;font-size:11px}
 #error,#feedback{color:#ffda86}
 @media(max-height:510px){section{padding:9px}#log{max-height:52px}}
 .compact{padding:7px}.compact header{position:static;margin-bottom:3px}
 .compact header small{display:none}.compact #log{max-height:38px}
 .compact #log div{margin:2px 0;padding:4px 7px}
 .compact .icon{height:32px;width:32px}
 </style>
 <section><header><div><b>Chat publik</b><small>Semua ruang · Jaga PIN dan kode ruang</small></div>
 <button class="icon" id="voice" title="Voice satu ruang" aria-label="Gabung voice satu ruang"></button>
 <button class="icon" id="mic" hidden aria-label="Aktifkan mikrofon"></button></header>
 <div id="log" role="log"></div>
 <form><input maxlength="240" placeholder="Tulis pesan…" aria-label="Pesan" autocomplete="off" required><button id="send">Kirim</button></form>
 <small id="error" role="status"></small>
 <small id="feedback" role="status"></small>
 <article hidden><p>Voice bersifat opsional. Koneksi langsung WebRTC dapat memperlihatkan alamat IP ke teman dan layanan STUN Google. Data koneksi sementara melewati server game. Suara dikirim langsung ke teman satu ruang. Game tidak merekam suara. Teman bisa merekam atau menyalin percakapan.</p>
 <p>Mic awalnya mati. Keluar voice untuk mencabut persetujuan.</p>
 <button id="join">Setuju &amp; gabung voice</button> <button id="no">Tolak</button></article>
 <aside hidden><p id="status"></p>
 <footer><button id="sound">Dengar ✓</button><button id="exit">Keluar voice</button></footer>
 <p id="note" role="status"></p></aside></section>`
 const q=s=>root.querySelector(s),panel=q('section'),mic=q('#mic'),audio=new Audio()
 audio.autoplay=true
 let signal,remote,pc,channel,sender,track,pending=0,timeout
 const icon='<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="9" y="2" width="6" height="13" rx="3"/><path d="M5 10v2a7 7 0 0 0 14 0v-2M12 19v3M8 22h8"/><path class="slash" d="M3 3l18 18" stroke="#ffcf70" stroke-width="2.5"/></svg>'
 mic.innerHTML=q('#voice').innerHTML=icon
 function label(){
  mic.title=track?'Matikan mikrofon':'Aktifkan mikrofon'
  mic.setAttribute('aria-label',mic.title)
  mic.setAttribute('aria-pressed',String(!!track))
  mic.classList.toggle('hot',!!track)
 }
 const tools=room.parentElement
 const blockers=[...document.querySelectorAll('#hud aside,#hud footer,#jump,#bearing,#tip,#stick,#chat')]
 function layout(){
  const rect=tools.getBoundingClientRect()
  if(!rect.height)return
  const left=rect.left,top=rect.bottom+10
  let width=Math.min(324,innerWidth-left-10),bottom=innerHeight-10
  for(const el of blockers){
   const r=el.getBoundingClientRect()
   if(!r.width||!r.height||r.bottom<=top||r.left>=left+width+10)continue
   // Keep the right controls accessible, or stop above a centered action.
   if(r.left-left>=244)width=Math.min(width,r.left-left-10)
   else bottom=Math.min(bottom,r.top-10)
  }
  const available=bottom-top
  Object.assign(panel.style,{left:left+'px',top:top+'px',width:width+'px',
   maxHeight:Math.max(0,available)+'px',visibility:available<48?'hidden':'visible'})
  panel.classList.toggle('compact',available<180)
 }
 const observer=new ResizeObserver(layout)
 for(const el of [tools,...blockers])observer.observe(el)
 window.addEventListener('resize',layout)
 layout()
 label()
 q('#voice').onclick=()=>{q('#feedback').textContent='';q('article').hidden=false;q('#voice').hidden=true;panel.scrollTop=panel.scrollHeight}
 q('#no').onclick=()=>{q('article').hidden=true;q('#voice').hidden=false}
 host.onkeydown=e=>{e.stopPropagation();if(e.key==='Escape'){q('input').blur();if(!signal)q('#no').onclick()}}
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
  q('article').hidden=true;q('aside').hidden=true;mic.hidden=true;q('#voice').hidden=false
  q('#note').textContent=''
  label()
 }
 q('#exit').onclick=reset
 function fail(){reset();q('#feedback').textContent='Voice terputus · Ulangi'}
 function line(who,msg,at){
  const log=q('#log'),row=document.createElement('div')
  row.dataset.at=at;row.textContent=who+' · '+msg
  log.append(row);if(log.childElementCount>50)log.firstChild.remove()
  log.scrollTop=log.scrollHeight

 }
 let after=0,busy=false,disposed=false
 async function refresh(body){
  if(disposed||busy||document.hidden)return
  busy=true
  try{
   const result=await exchange({after,body,name:body?username():undefined})
   if(disposed)return
   for(const row of [...q('#log').children])if(+row.dataset.at<result.now-600000)row.remove()
   for(const m of result.messages){
    if(m.id<=after)continue
    line(m.mine?'Aku':m.name,m.body,m.at)
    after=m.id
   }
   if(body&&q('input').value.trim()===body)q('input').value=''
   if(body||q('#error').dataset.retry)q('#error').textContent=''
   delete q('#error').dataset.retry
  }catch(e){
   if(!body)q('#error').dataset.retry='1'
   q('#error').textContent=e.status?e.message:'Chat belum tersambung.'
  }finally{busy=false}
 }
 refresh()
 const poll=setInterval(refresh,2500)
 q('form').onsubmit=async e=>{
  e.preventDefault()
  const msg=q('input').value.trim()
  if(!msg||q('#send').disabled)return
  q('#send').disabled=true
  while(busy&&!disposed)await new Promise(resolve=>setTimeout(resolve,100))
  await refresh(msg)
  q('#send').disabled=false
 }
 function bind(c){
  channel=c
  c.onopen=()=>{
   if(channel!==c)return
   clearTimeout(timeout)
   q('#status').textContent='Voice · 2 pemain'
   mic.disabled=false
  }
  c.onclose=()=>{if(channel===c)fail()}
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
  if(!window.RTCPeerConnection){q('#no').onclick();q('#feedback').textContent='Voice tidak tersedia';return}
  signal={id:crypto.randomUUID()}
  q('article').hidden=true;q('aside').hidden=false;mic.hidden=false
  mic.disabled=true
  q('#status').textContent='Menunggu persetujuan teman…';panel.scrollTop=panel.scrollHeight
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
 destroy(){disposed=true;clearInterval(poll);observer.disconnect();window.removeEventListener("resize",layout);reset();host.remove();document.removeEventListener('visibilitychange',background);window.removeEventListener('pagehide',reset)}}
}
