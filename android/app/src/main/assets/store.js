const tables=['collections','fields','items','values','photos']
const initial=()=>({...Object.fromEntries(tables.map(k=>[k,[]])),icons:{},list:{},dirty:{},uploads:{},server:'',enabled:false})
let db=JSON.parse(Device.load()||'null')||initial()
const now=()=>new Date().toISOString()
const live=(table,parent={})=>db[table].filter(r=>!r.deletedAt&&Object.keys(parent).every(k=>parent[k]===r[k]))
const byOrder=(a,b)=>a.sortOrder-b.sortOrder
const fields=collectionId=>live('fields',{collectionId}).sort(byOrder)
const photos=itemId=>live('photos',{itemId}).sort(byOrder)
function update(r,props){
 if(Object.keys(props).some(k=>JSON.stringify(r[k])!==JSON.stringify(props[k]))){
   Object.assign(r,props,{updatedAt:now()})
   db.dirty[r.id]=true
 }
 return r
}
function create(table,props,id=crypto.randomUUID().toUpperCase()){
 const r={id,createdAt:now(),deletedAt:null}
 db[table].push(r)
 return update(r,props)
}
function erase(r){
 for(const [table,key] of [['fields','collectionId'],['items','collectionId'],['values','fieldId'],['values','itemId'],['photos','itemId']]){
   live(table,{[key]:r.id}).forEach(erase)
 }
 update(r,{deletedAt:now()})
 delete db.uploads[r.id]
}
function addCollection(name){
 const c=create('collections',{name,totalInSet:null})
 catalog.forEach(([key,label,typeRaw,isEnabled,dropdownOptions],sortOrder)=>
  create('fields',{collectionId:c.id,key,label,typeRaw,isEnabled,dropdownOptions,sortOrder,isBuiltIn:true}))
 return c
}
function raw(item,f,index){
 if(!f)return ''
 if(f.key==='status')return item.statusRaw==='wanted'?'Wanted':'Owned'
 if(f.key==='totalInSet')return current().totalInSet??''
 const v=index?index.get(item.id+f.id):live('values',{fieldId:f.id,itemId:item.id})[0]
 if(f.typeRaw==='tags')return v?.stringValue?.replaceAll('\n',', ')??''
 return v?.numberValue??v?.boolValue??v?.dateValue?.slice(0,10)??v?.stringValue??''
}
function setStatus(item,statusRaw){
 update(item,{statusRaw})
 const f=fields(item.collectionId).find(f=>f.key==='status')
 if(f)writeValue(item,f,statusRaw==='wanted'?'Wanted':'Owned')
}
function setTotal(totalInSet){
 update(current(),{totalInSet})
 const f=fields(cid).find(f=>f.key==='totalInSet')
 if(f)for(const item of live('items',{collectionId:cid}))writeValue(item,f,totalInSet??'')
}
function setValue(item,f,x){
 if(f.key==='status')return setStatus(item,x.toLowerCase())
 if(f.key==='totalInSet')return setTotal(x===''?null:Number(x))
 writeValue(item,f,x)
}
function writeValue(item,f,x){
 if(f.typeRaw==='tags')x=x.split(/[,\n]/).map(y=>y.trim()).filter(Boolean).join('\n')
 const v=live('values',{itemId:item.id,fieldId:f.id})[0]
 if(x===''&&!v)return
 const data={stringValue:null,numberValue:null,dateValue:null,boolValue:null}
 if(x!=='')switch(f.typeRaw){
 case 'number':case 'price':data.numberValue=Number(x);break
 case 'bool':data.boolValue=x==='true';break
 case 'date':data.dateValue=x+'T00:00:00.000Z';break
 default:data.stringValue=x
 }
 if(x!==''&&data.stringValue===null)data.stringValue=String(data.numberValue??data.boolValue??data.dateValue)
 if(v)update(v,data)
 else create('values',{itemId:item.id,fieldId:f.id,...data})
}
function persist(schedule=true){
 if(!Device.save(JSON.stringify(db))){alert('Could not save changes. Check device storage.');throw Error('Storage')}
 if(schedule)activate()
}
let timer,busy=false,again=false,seq=0,pending=new Map()
function activate(){
 clearTimeout(timer)
 if(db.enabled)timer=setTimeout(sync,1300)
}
function request(server,path,body=null){
 return new Promise((ok,fail)=>{
   pending.set(++seq,{ok,fail})
   Device.request(seq,server,path,body)
 })
}
function reply(n,error,data){
 const p=pending.get(n);pending.delete(n)
 if(error)p.fail(Error(error));else p.ok(data)
}
function normalize(s){
 s=s.trim().replace(/\/+$/,'')
 if(!s.includes('://'))s='https://'+s
 const u=new URL(s)
 if(!/^https?:$/.test(u.protocol)||u.username||u.password||u.search||u.hash)throw Error('Invalid URL')
 return s
}
function showStatus(text){
 db.message=text
 const el=document.getElementById('message')
 if(el)el.textContent=text
}
function merge(batch){
 const uuid=/^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i
 if(!Number.isFinite(Date.parse(batch.serverTime)))throw Error('Invalid server time')
 for(const k of tables){
   if(!Array.isArray(batch[k]))throw Error('Invalid response')
   for(const r of batch[k]){
     if(!Number.isFinite(Date.parse(r.updatedAt)))throw Error('Invalid timestamp')
     for(const key of ['id','itemId','fieldId','collectionId']){
       if(key!=='id'&&!(key in r))continue
       if(!uuid.test(r[key]))throw Error('Invalid ID')
       r[key]=r[key].toUpperCase()
     }
     if(k==='fields')r.dropdownOptions??=[]
     if(k==='photos')r.createdAt??=r.updatedAt
   }
 }
 for(const k of tables){
   const index=new Map(db[k].map(r=>[r.id,r]))
   for(const r of batch[k]){
     const old=index.get(r.id)
     if(old&&Date.parse(old.updatedAt)>=Date.parse(r.updatedAt))continue
     if(old)Object.assign(old,r)
     else{db[k].push(r);index.set(r.id,r)}
     delete db.dirty[r.id]
   }
 }
}
async function sync(){
 if(!db.enabled)return
 if(busy){again=true;return}
 busy=true
 try{
   if(!Device.hasKey())throw Error(t('Enter a user key before syncing.'))
   const server=normalize(db.server)
   showStatus(t('Syncing…'))
   const batch=Object.fromEntries(tables.map(k=>[k,db[k].filter(r=>db.dirty[r.id])]))
   const sent=Object.values(batch).flat().map(r=>[r,r.updatedAt])
   const pushed=JSON.parse(await request(server,'/api/sync/push',JSON.stringify(batch)))
   if(!Array.isArray(pushed.rejected))throw Error('Invalid push response')
   let failure
   for(const id of Object.keys(db.uploads)){
     try{await request(server,'/api/photos/'+id,id);delete db.uploads[id]}
     catch(e){failure=e}
   }
   const since=db.cursor?new Date(Date.parse(db.cursor)-300000).toISOString():'0'
   const incoming=JSON.parse(await request(server,'/api/sync/pull?since='+encodeURIComponent(since)))
   merge(incoming)
   for(const [r,date] of sent)if(r.updatedAt===date)delete db.dirty[r.id]
   for(const p of live('photos')){
     if(!Device.exists(p.id))await request(server,'/api/photos/'+p.id)
   }
   db.cursor=incoming.serverTime
   if(failure)throw failure
   showStatus('✓ '+live('collections').length+' collections · '+live('items').length+' items · '+new Date().toLocaleTimeString())
 }catch(e){showStatus(e.message)}
 finally{
   busy=false
   persist(false)
   if(['home','items','detail'].includes(page)&&!document.querySelector('dialog[open]'))render()
   if(again){again=false;activate()}
 }
}
