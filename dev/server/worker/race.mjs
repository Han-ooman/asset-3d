const response=(data,status=200)=>Response.json(data,{status,headers:{'cache-control':'no-store'}})
const error=(error,status=409)=>response({error},status)
function entrant(name){
 return {name:String(name||'Pemain').replace(/[^\p{L}\p{N} ._-]/gu,'').slice(0,20),x:0,v:0,t:0,finish:0,n:0,last:-1}
}
function advance(r,t){
 if(r.finish||t<=r.t)return
 const decay=Math.exp(r.t-t),dx=r.v*(1-decay)
 if(r.x+dx>=150){
  r.finish=r.t-Math.log(1-(150-r.x)/r.v);r.x=150;r.v=0
 }else{r.x+=dx;r.v*=decay}
 r.t=t
}
function paddle(r,t){
 advance(r,t);if(!r.finish)r.v=Math.min(10,r.v+2.45)
 r.last=t;r.n++
}
export async function race(db,{code,side,token,action,name,id,taps,color},now){
 if(!['register','poll','cancel','inspect'].includes(action))return error('Aksi tidak dikenal',400)
 for(let tries=0;tries<6;tries++){
 const row=await db.prepare('SELECT race FROM duo WHERE code=? AND '+side+'=? AND expiry>?').bind(code,token,now).first()
 if(!row)return error('Ruang ditutup',410)
 let r=JSON.parse(row.race||'null')
 const lanes=[...'abcde']
 const fresh=!r||r.wonAt&&now-r.wonAt>4500||now>r.start+90000||r.done||Object.values(r.players).every(p=>p.bot||p.finish)
 if(action==='inspect')return response({now,side,race:fresh?null:r})
 const available=()=>[0,1,2,3,4].find(i=>!Object.values(r.players).some(p=>p.color===i))
 if(action==='register'){
  if(color!==undefined&&(!Number.isInteger(color)||color<0||color>4))return error('Warna tidak valid',400)
  if(!fresh&&!r.players[side]&&color!==undefined&&Object.values(r.players).some(p=>p.color===color))return error('Warna sudah dipilih. Pilih warna lain.')
  if(fresh){
   r={id:crypto.randomUUID(),first:side,until:now+15000,start:now+15000,players:{},done:false}
   r.players[side]={...entrant(name),color:color??available()}
  }else if(!r.players[side]){
   if(now>=r.until)return error('Lomba sedang berlangsung. Daftar lagi setelah finis.')
   r.players[side]={...entrant(name),color:color??available()};if(Object.keys(r.players).length===5){r.start=Math.min(r.start,now+3500);r.until=now}
  }else if(r.players[side].bot||r.players[side].left)return error('Tunggu lomba selesai.')
 }else if(!r||r.id!==id||!r.players[side]||r.players[side].bot)return error('Sesi lomba selesai.')
 if(action==='cancel'){
  if(now<r.until){
   delete r.players[side]
   r.first=Object.keys(r.players)[0]
   if(!r.first)r=null
  }else if(Object.keys(r.players).length===1)r=null
  else if(!r.players[side].finish){r.players[side].left=true;r.players[side].bot=true}
 }
 if(r&&now>=r.start){
  const t=Math.min(90,(now-r.start)/1000)
  for(const k of lanes){
   const p=r.players[k]??={...entrant(({a:'Rizal',b:'Amir',c:'Hasan',d:'Budi',e:'Iwan'})[k]),bot:true,color:available()}
   if(p.bot){
    const gap=.39+lanes.indexOf(k)*.025
    for(let u=Math.max(0,p.last+gap,p.t);u<=t&&!p.finish;u+=gap)paddle(p,u)
   }else if(k===side&&Number.isInteger(taps)&&taps>p.n){
    const count=Math.min(6,taps-p.n)
    for(let j=count-1;j>=0;j--){
     const u=Math.max(p.t,p.last+.19,t-j*.19)
     if(u<=t+.00001&&!p.finish)paddle(p,u)
    }
   }
   if(p.bot||k===side)advance(p,t)
  }
  if(!r.winner){
   const results=Object.keys(r.players).filter(k=>r.players[k].finish).sort((a,b)=>r.players[a].finish-r.players[b].finish)
   if(results.length){r.winner=results[0];r.wonAt=now}
  }
  r.done=t>=90||Object.values(r.players).every(p=>p.finish>0)
 }
 const changed=await db.prepare('UPDATE duo SET race=? WHERE code=? AND '+side+'=? AND race IS ? RETURNING code').bind(r?JSON.stringify(r):null,code,token,row.race).first()
 if(changed)return response({now,side,race:r})
 }
 return error('Coba lagi',503)
}
