const fs=require('node:fs')
const es=require('../game/node_modules/esbuild')
fs.cpSync('../game/dist','dist/client',{recursive:true})
es.buildSync({entryPoints:['worker/index.mjs'],bundle:true,format:'esm',loader:{'.html':'text'},outfile:'dist/server/index.js'})
