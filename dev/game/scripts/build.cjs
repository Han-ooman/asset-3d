const fs=require('fs'),es=require('esbuild'),assert=require('node:assert')
const dir="dist"
 fs.mkdirSync(dir,{recursive:true})
 for(const name of ['world','race']){
 const file=dir+'/'+name+'.js'
 es.buildSync({entryPoints:['src/'+name+'/main.js'],define:{MOBILE:"false"},bundle:true,minify:true,outfile:file,banner:{js:'/*'+fs.readFileSync('LICENSE-three.txt','utf8')+'*/'}})
 let html=fs.readFileSync('src/ui/'+name+'.html','utf8')
 const js=fs.readFileSync(file,'utf8')
 for(const term of name==='world'?['onkeydown','onkeyup','WASD','arrowright']:['onkeydown','Tekan Spasi'])assert.equal((js+html).includes(term),true,name+' '+term)
 if(name==='world')assert(js.includes('onpointerdown')&&js.includes('onpointerup'))
 fs.writeFileSync(dir+'/'+(name==='world'?'index':'race')+'.html',html+'<script src="./'+name+'.js"></script></html>')
 }
 fs.cpSync('assets/runtime',dir,{recursive:true})
