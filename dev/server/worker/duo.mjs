import {race} from './race.mjs'
const alphabet='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
const reply=(body,status=200)=>Response.json(body,{status,headers:{'cache-control':'no-store'}})
const error=(msg,status=400)=>reply({error:msg},status)
const lifetime=15*60*1000
export async function duo(req,db){
 if(req.method!=='POST')return error('Gunakan POST',405)
 if(!req.headers.get('content-type')?.startsWith('application/json')||Number(req.headers.get('content-length'))>16384)return error('Format tidak sesuai')
 let data
 try{const raw=await req.text();if(raw.length>16384)return error('Data terlalu besar');data=JSON.parse(raw)}catch{return error('Data tidak sesuai')}
 const {op,code,token,side,pos}=data||{},now=Date.now()
 if(!db)return error('Server belum siap',503)
 if(op==='create'){
  await db.prepare('DELETE FROM duo WHERE expiry<?').bind(now).run()
  const id=Array.from(crypto.getRandomValues(new Uint8Array(8)),x=>alphabet[x%32]).join('')
  const secret=crypto.randomUUID()
  await db.prepare('INSERT INTO duo(code,a,ta,tb,expiry) VALUES (?,?,?,0,?)').bind(id,secret,now,now+lifetime).run()
  return reply({code:id,token:secret,side:'a'})
 }
 if(!/^[A-Z2-9]{8}$/.test(code))return error('Periksa kode ruang.')
 if(op==='join'){
  const secret=crypto.randomUUID()
  const row=await db.prepare('UPDATE duo SET b=?,tb=?,pb=NULL WHERE code=? AND expiry>? AND ta>? AND (b IS NULL OR tb<?) RETURNING code').bind(secret,now,code,now,now-20000,now-30000).first()
  return row?reply({code,token:secret,side:'b'}):error('Ruang penuh atau tidak aktif. Periksa kode dan koneksi pembuat ruang.',409)
 }
 if(!['a','b'].includes(side)||typeof token!=='string'||token.length!==36)return error('Sesi tidak sesuai',403)
 if(op==='race')return race(db,data,now)
 if(op==='public'){
  const active=await db.prepare('SELECT 1 FROM duo WHERE code=? AND '+side+'=? AND expiry>? AND t'+side+'>?').bind(code,token,now,now-30000).first()
  if(!active)return error('Ruang tidak aktif.',410)
  // A non-secret session identifier for rate limiting. Never return room data.
  const author=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(token)))).join('-')
  if(data.body!==undefined){
   const body=typeof data.body==='string'?data.body.replace(/[\p{Cc}\p{Cf}]/gu,' ').trim():''
   if(!body||body.length>240||body.toUpperCase().includes(code))return error('Periksa pesan. Jangan bagikan kode ruang.')
   const name=String(data.name||'').replace(/[^\p{L}\p{N} ._-]/gu,'').trim().slice(0,20)||'Pemain'
   const sent=await db.prepare('INSERT INTO messages(author,name,body,at) SELECT ?,?,?,? WHERE NOT EXISTS (SELECT 1 FROM messages WHERE author=? AND at>?) RETURNING id').bind(author,name,body,now,author,now-1500).first()
   if(!sent)return error('Tunggu sebentar sebelum kirim lagi.',429)
   await db.prepare('DELETE FROM messages WHERE at<? OR id<=?').bind(now-600000,sent.id-100).run()
  }
  const rows=await db.prepare('SELECT id,name,body,at,author=? AS mine FROM messages WHERE at>? AND id>? ORDER BY id DESC LIMIT 50').bind(author,now-600000,Number.isSafeInteger(data.after)?data.after:0).all()
  return reply({now,messages:rows.results.reverse()})
 }
 if(op==='leave'){
  await db.prepare(side==='a'?'DELETE FROM duo WHERE code=? AND a=?':'UPDATE duo SET b=NULL,pb=NULL,tb=0 WHERE code=? AND b=?').bind(code,token).run()
  return reply({ok:true})
 }
 if(op!=='sync'||!pos||![pos.x,pos.y,pos.z,pos.rot].every(n=>Number.isFinite(n)&&Math.abs(n)<500)||(!Number.isInteger(pos.room)||pos.room<0||pos.room>999))return error('Posisi tidak valid')
 const {x,y,z,rot,room}=pos
 const look=[0,1,2,3].map(i=>Number.isInteger(pos.look?.[i])&&pos.look[i]>=0&&pos.look[i]<=(i===2?1:3)?pos.look[i]:0)
 const s=data.signal,valid=id=>typeof id==="string"&&/^[a-f0-9-]{36}$/.test(id)
 const signal=valid(s?.id)?{id:s.id,to:valid(s.to)?s.to:undefined,sdp:typeof s.sdp==="string"&&s.sdp.length<12000?s.sdp:undefined}:undefined
 const clean=JSON.stringify({signal,x,y,z,rot,room,look,gender:pos.gender===1?1:0,water:[1,2].includes(pos.water)?pos.water:0,cycling:!!pos.cycling})
 const other=side==='a'?'b':'a'
 const row=await db.prepare('UPDATE duo SET p'+side+'=?,t'+side+'=?,expiry=? WHERE code=? AND '+side+'=? AND expiry>? RETURNING p'+other+' AS state,t'+other+' AS seen,race').bind(clean,now,now+lifetime,code,token,now).first()
 if(!row)return error('Ruang sudah ditutup. Buat atau masuk ruang lagi.',410)
 const wait=row.race&&JSON.parse(row.race)
 return reply({sample:row.seen,waiting:!!(wait&&wait.first!==side&&wait.until>now),peer:row.state&&now-row.seen<6000?JSON.parse(row.state):null})
}
