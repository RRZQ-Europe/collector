const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict')
const source=['catalog','store'].map(k=>fs.readFileSync(__dirname+'/../app/src/main/assets/'+k+'.js','utf8')).join('\n')
vm.runInNewContext(source+`
const collection=addCollection('Coins'),cid=collection.id,current=()=>collection
const field=k=>fields(cid).find(f=>f.key===k)
assert.equal(fields(cid).length,18)
const item=create('items',{collectionId:cid,statusRaw:'owned'})
setStatus(item,'wanted')
setTotal(75)
const value=k=>live('values',{itemId:item.id,fieldId:field(k).id})[0]
assert.equal(value('status').stringValue,'Wanted')
assert.equal(value('totalInSet').numberValue,75)
for(const [k,v] of [['year','1982'],['tags','silver, mint'],['acquiredDate','2020-06-02'],['estimatedValue','12.5']]){
 setValue(item,field(k),v)
 assert.equal(String(raw(item,field(k))),v)
}
assert.equal(value('tags').stringValue,'silver\\nmint')
assert.equal(value('year').stringValue,'1982')
const batch={...initial(),serverTime:now()}
batch.collections=[{...collection,name:'Old',updatedAt:'2000-01-01T00:00:00Z'}]
merge(batch);assert.equal(collection.name,'Coins')
batch.collections[0].updatedAt='2099-01-01T00:00:00Z'
merge(batch);assert.equal(collection.name,'Old')
erase(collection)
for(const k of tables)assert.equal(live(k).length,0)
`,{Device:{load:()=>''},assert,crypto:require('node:crypto')})
console.log('Collector model tests passed')
