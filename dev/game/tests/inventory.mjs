import {inventory,inventoryItems} from '../src/world/inventory.js'
import assert from 'node:assert/strict'
const old={count:3,best:900,last:700,grams:2000}
assert.equal(inventoryItems(old,[])[0].badge,'×3')
const e={...old,count:14,grams:7500,weights:Array(11).fill(500)}
assert.equal(inventoryItems(e,[])[11].info,'3 ikan · 2000 g')
function el(tag='div'){
 return {tagName:tag.toUpperCase(),dataset:{},children:[],append(b){this.children.push(b)},replaceChildren(){this.children=[]},setAttribute(k,v){this[k]=v},get firstChild(){return this.children[0]},get lastChild(){return this.children.at(-1)},set innerHTML(html){this.children=Array.from(html.matchAll(/<(svg|strong|small|span|div)\b/g),()=>el())}}
}
globalThis.document={createElement:el}
function open(data){
 const parts={filters:el(),pages:el(),itemInfo:el(),slots:el(),bagStats:el()}
 parts.pages.children=[el(),el(),el()]
 inventory({querySelector:s=>parts[s.slice(1)]},data,['Ayu'])
 return parts
}
const {filters,slots,pages,itemInfo}=open(e)
assert.equal(slots.children.length,9)
filters.children[1].onclick();pages.lastChild.onclick()
slots.children[2].onclick();assert.equal(itemInfo.children[1].textContent,'Tangkapan lama')
filters.children[2].onclick();assert(pages.hidden);slots.children[1].onclick()
assert.equal(itemInfo.children[1].textContent,'Kail')
filters.children[3].onclick();assert.equal(itemInfo.children[1].textContent,'Cap Ayu')
const empty=open({count:0,best:0,last:0,grams:0})
empty.filters.children[1].onclick();assert.equal(empty.itemInfo.children[1].textContent,'Belum ada ikan')
console.log('Tabs, 9 slots, paging, selection, old catches and empty Ember OK')
