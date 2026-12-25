const fs=require('fs'),es=require('esbuild'),assert=require('node:assert')
for(const mobile of [true,false]){
 const dir=mobile?'../assets/game':'dist'
 fs.mkdirSync(dir,{recursive:true})
 for(const name of ['world','race']){
 const file=dir+'/'+name+'.js'
 es.buildSync({entryPoints:['src/'+name+'/main.js'],define:{MOBILE:String(mobile)},bundle:true,minify:true,outfile:file,banner:{js:'/*'+fs.readFileSync('LICENSE-three.txt','utf8')+'*/'}})
 let html=fs.readFileSync('src/ui/'+name+'.html','utf8')
 if(mobile)html=html.replace('Gunakan <b>WASD / panah</b> atau tahan jari maupun mouse ke arah tujuan.','Tahan jari di layar ke arah tujuan.')
 const js=fs.readFileSync(file,'utf8')
 for(const term of name==='world'?['onkeydown','onkeyup','WASD','arrowright']:['onkeydown','Tekan Spasi'])assert.equal((js+html).includes(term),!mobile,name+' '+term)
 if(name==='world')assert(js.includes('onpointerdown')&&js.includes('onpointerup'))
 fs.writeFileSync(dir+'/'+(name==='world'?'index':'race')+'.html',html+'<script src="./'+name+'.js"></script></html>')
 }
 fs.cpSync('assets/runtime',dir,{recursive:true})
}
