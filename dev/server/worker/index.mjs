import {duo} from './duo.mjs'
import home from '../dist/client/index.html'
import race from '../dist/client/race.html'
export default {async fetch(req,env){
 const path=new URL(req.url).pathname
 if(path==='/api/duo'){
  try{return await duo(req,env.DB)}catch{return Response.json({error:'Server sibuk. Coba lagi.'},{status:503})}
 }
 if(['/','/index.html','/race.html','/race'].includes(path))return new Response(path.startsWith('/race')?race:home,{headers:{'content-type':'text/html; charset=utf-8','cache-control':'no-cache'}})
 return env.ASSETS?env.ASSETS.fetch(req):new Response('Not found',{status:404})
}}
