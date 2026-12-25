import {track,sample} from '../src/world/nearby.js'
import assert from 'node:assert/strict'
for(const gap of [130,240,380,550]){
 const a=track({id:'duo',room:0,sample:10,x:0,y:0,z:0,rot:3},null,0)
 const b=track({...a,x:2,sample:10+gap,jitter:40,rot:-3},a,gap)
 assert.equal(sample(b,gap).x,0)
 assert.equal(sample(b,gap+b.duration/2).x,1)
 assert.equal(sample(b,gap+900).x,2)
 assert.equal(track(a,b,gap+1),b)
 assert(!track({...b,from:undefined,room:1},a,gap).from)
}
console.log('Interpolation OK')
