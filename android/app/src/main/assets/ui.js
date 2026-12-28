const main=document.querySelector('main'), lang=navigator.language.split('-')[0]
const t=k=>translations[k]?.[lang]??k
let page='home',cid,iid,query='',sort='Name',filter='All',draft=[],iconTarget,editing
const current=()=>live('collections',{id:cid})[0]
const selected=()=>live('items',{id:iid})[0]
const enabled=()=>fields(cid).filter(f=>f.isEnabled)
const label=f=>f.isBuiltIn?t(f.label):f.label
function el(tag,cls,...children){
 const node=document.createElement(tag);node.className=cls
 node.append(...children.filter(x=>x!=null));return node
}
const div=(cls,...args)=>el('div',cls,...args)
const para=x=>el('p','',t(x))
function btn(text,fn,cls='',a11y=text){
 const b=el('button',cls,t(text));b.onclick=fn;b.setAttribute('aria-label',t(a11y));return b
}
function input(value='',type='text',placeholder=''){
 const e=el(type==='longText'?'textarea':'input','')
 e.type=type;e.value=value;e.placeholder=t(placeholder);return e
}
function select(options,x,fn,labels=options){
 const e=el('select','')
 options.forEach((v,i)=>e.add(new Option(t(labels[i]),v)))
 e.value=x;e.onchange=()=>fn?.(e.value);return e
}
function image(id){
 const img=el('img','');img.src=id+'.jpeg';img.loading='lazy';img.alt=t('Photo');return img
}
function modal(title,...content){
 const d=el('dialog','',el('nav','',el('b','',t(title)),btn('×',()=>d.close(),'round','Close')),...content)
 document.body.append(d);d.onclose=()=>d.remove();d.showModal();return d
}
function go(next){page=next;render();scrollTo(0,0)}
function back(){
 const d=document.querySelector('dialog[open]')
 if(d){d.close();return true}
 if(page==='home')return false
 go(({edit:iid?'detail':'items',detail:'items',fields:'items'})[page]||'home');return true
}
function render(){
 main.replaceChildren()
 if(!['home','settings'].includes(page)&&!current())page='home'
 if(page==='detail'&&!selected())page='items'
 ;({home,items,settings,detail,edit,fields:configure})[page]()
}
function header(title,...actions){
 main.append(el('nav','',page==='home'?btn('⚙',()=>go('settings'),'round','Settings'):btn('‹',back,'round','Back'),div('row',...actions)),el('h1','',title))
}
function empty(icon,title,text,action){
 return div('empty',div('symbol',icon),el('h2','',t(title)),para(text),action)
}
function collectionForm(c){
 const name=input(c?.name||'','text','Name')
 let cover=null
 const preview=div('row')
 function choose(camera){
   iconTarget=id=>{cover=id;preview.replaceChildren(image(id))}
   Device.pick(camera)
 }
 const d=modal(c?'Rename':'New collection',name,c?null:div('',preview,div('row',btn('Camera',()=>choose(true)),btn('Photo library',()=>choose(false)))),btn('Save',()=>{
   const value=name.value.trim()
   if(!value)return alert(t('Enter a name.'))
   if(c)update(c,{name:value});else{const created=addCollection(value);if(cover)db.icons[created.id]=cover}
   persist();d.close();render()
 },'full primary'))
 name.focus()
}
function manage(c){
 const d=modal(c.name,btn('Rename',()=>{d.close();collectionForm(c)},'full'),
 btn('Change icon',()=>{d.close()
   const chooser=modal('Change icon',...['Camera','Photo library'].map((source,i)=>btn(source,()=>{
     iconTarget=id=>{db.icons[c.id]=id;persist(false);render()};chooser.close();Device.pick(i===0)
   },'full')))},'full'),
 db.icons[c.id]?btn('Remove icon',()=>{delete db.icons[c.id];persist(false);d.close();render()},'full'):null,
 btn('Delete',()=>{if(confirm(t('Delete')+' “'+c.name+'”?')){erase(c);persist();d.close();render()}},'full danger'))
}
function home(){
 header('Collector',btn('＋',()=>collectionForm(),'round','New collection'))
 const grid=div('grid')
 for(const c of live('collections').sort((a,b)=>a.name.localeCompare(b.name))){
   const records=live('items',{collectionId:c.id}).sort((a,b)=>a.createdAt.localeCompare(b.createdAt)||a.id.localeCompare(b.id))
   const count=records.length,cover=db.icons[c.id]||(count&&photos(records[0].id)[0]?.id)
   const card=btn('',()=>{cid=c.id;filter='All';sort='Name';query='';go('items')},'crate',c.name)
   card.append(div('cover',cover?image(cover):div('','▧')),el('b','',c.name),el('small','',count+' '+(count===1?'item':'items')))
   card.oncontextmenu=e=>{e.preventDefault();manage(c)}
   let start
   card.ontouchstart=e=>start=e.touches[0].clientX
   card.ontouchend=e=>{if(start-e.changedTouches[0].clientX>65)manage(c)}
   grid.append(card)
 }
 main.append(grid.childElementCount?grid:empty('▱','No collections yet','Start a collection for cards, comics, coins, or anything you keep.',btn('New collection',()=>collectionForm(),'primary')))
}
function display(f,x){
 if(x==='')return ''
 if(f.typeRaw==='date')return new Date(x+'T12:00:00').toLocaleDateString()
 if(f.typeRaw==='price')return Number(x).toLocaleString(undefined,{style:'currency',currency:Device.currency()})
 if(f.typeRaw==='bool')return t(x?'Yes':'No')
 if(f.typeRaw==='dropdown'&&f.isBuiltIn)return t(x)
 return String(x)
}
function snapshot(item,index){
 const fs=enabled(),values={},lines=[]
 for(const f of fs)values[f.key]=raw(item,f,index)
 for(const f of fs){
   const k=f.key
   if(['name','photo','totalInSet','status'].includes(k)||values[k]==='')continue
   let text=display(f,values[k])
   if(k==='itemNumber'&&values.totalInSet!=null&&values.totalInSet!=='')text+=' / '+values.totalInSet
   lines.push([label(f),text,k])
 }
 return {item,values,lines,name:String(values.name||'—'),pics:'photo' in values?photos(item.id):[]}
}
function items(){
 const add=()=>{iid=null;go('edit')}
 header(current().name,btn('Fields',()=>go('fields')),btn(db.list[cid]?'▦':'☰',()=>{db.list[cid]=!db.list[cid];persist(false);render()},'round',db.list[cid]?'Grid':'List'),btn('＋',add,'round','Add item'))
 const all=live('items',{collectionId:cid})
 const owned=all.filter(x=>x.statusRaw==='owned').length
 main.append(para(owned+' '+t('Owned').toLocaleLowerCase()+', '+(all.length-owned)+' '+t('Wanted').toLocaleLowerCase()))
 if(enabled().some(f=>f.key==='totalInSet')){
   const total=input(current().totalInSet??'','text','Not set')
   total.inputMode='decimal';total.className='grow'
   total.onchange=()=>{
     const x=total.value.trim().replace(',','.')
     if(!Number.isFinite(Number(x))){total.value=current().totalInSet??'';return}
     setTotal(x===''?null:Number(x));persist()
     data.splice(0,data.length,...snapshots());refresh()
   }
   main.append(div('row',el('b','grow',t('Total in set')),total))
 }
 const search=input(query,'search','Search items'),grid=div(db.list[cid]?'list':'grid')
 function snapshots(){
   const index=new Map(live('values').map(v=>[v.itemId+v.fieldId,v]))
   return all.map(item=>snapshot(item,index))
 }
 const data=snapshots()
 function refresh(){
   grid.replaceChildren()
   const arr=data.filter(s=>(filter==='All'||s.item.statusRaw===filter.toLowerCase())&&Object.values(s.values).join(' ').toLocaleLowerCase().includes(query.trim().toLocaleLowerCase()))
   const val=s=>s.values[sort==='Year'?'year':'itemNumber']
   const num=s=>val(s)===''||val(s)==null?Infinity:Number(val(s))
   arr.sort((a,b)=>(sort==='Recently added'?Date.parse(b.item.createdAt)-Date.parse(a.item.createdAt):sort==='Name'?0:num(a)-num(b))||a.name.localeCompare(b.name,undefined,{numeric:true}))
   for(const s of arr){
     const card=btn('',()=>{iid=s.item.id;go('detail')},'plaque',s.name)
     if(s.pics.length)card.append(image(s.pics[0].id))
     card.append(el('b','',s.name))
     for(const [l,v,k] of s.lines.slice(0,2))card.append(div('',(['year','itemNumber'].includes(k)?'':l+' · ')+v))
     const actions=()=>{
       const d=modal(s.name,btn(s.item.statusRaw==='owned'?'Wanted':'Owned',()=>{
         setStatus(s.item,s.item.statusRaw==='owned'?'wanted':'owned');persist();d.close();render()
       },'full'),btn('Delete',()=>{if(confirm(t('Delete')+' “'+s.name+'”?')){erase(s.item);persist();d.close();render()}},'full danger'))
     }
     card.oncontextmenu=e=>{e.preventDefault();actions()}
     let start
     card.ontouchstart=e=>start=e.touches[0].clientX
     card.ontouchend=e=>{if(start-e.changedTouches[0].clientX>65)actions()}
     grid.append(card)
   }
   grid.className=arr.length?(db.list[cid]?'list':'grid'):''
   if(!arr.length)grid.append(empty('▦',data.length?(query?'No results':'No items with this status'):'No items yet',data.length?'Try All, or add an item with this status.':current().name,btn('Add item',add,'primary')))
 }
 search.oninput=()=>{query=search.value;refresh()}
 const order=select(['Name','Year','Number','Recently added'],sort,v=>{sort=v;refresh()})
 order.setAttribute('aria-label',t('Sort'))
 main.append(div('tools',search,order),div('segments',...['All','Owned','Wanted'].map(k=>btn(k,()=>{filter=k;render()},filter===k?'on':''))),grid)
 refresh()
}
function showPhoto(id){
 const img=image(id),frame=div('zoom',img)
 const d=modal('Photo',frame);d.id='viewer'
 img.onclick=()=>frame.classList.toggle('large')
}
function detail(){
 const s=snapshot(selected())
 header(current().name,btn('Edit',()=>go('edit')))
 main.append(div('segments',...['Owned','Wanted'].map(x=>btn(x,()=>{
   setStatus(s.item,x.toLowerCase());persist();render()
 },s.item.statusRaw===x.toLowerCase()?'on':''))))
 if(s.pics.length){
   const gallery=div('gallery')
   for(const p of s.pics){
     const img=image(p.id)
     img.onclick=()=>{showPhoto(p.id)}
     gallery.append(img)
   }
   main.append(gallery)
 }
 main.append(el('h2','',s.name))
 const panel=div('panel')
 for(const [key,value] of s.lines)panel.append(el('small','',key),div('detail',value))
 main.append(s.lines.length?panel:para('No other details yet.'),btn('Delete item',()=>{
   if(confirm(t('Delete')+' “'+s.name+'”?')){erase(s.item);persist();go('items')}
 },'full danger'))
}
function controls(array,i,changed){
 return [-1,1].map(delta=>{
   const j=i+delta
   const b=btn(delta<0?'↑':'↓',()=>{array.splice(j,0,...array.splice(i,1));changed()},'',delta<0?'Move up':'Move down')
   b.disabled=j<0||j>=array.length
   return b
 })
}
function picked(id){
 if(iconTarget){
   iconTarget(id);iconTarget=null
 }else if(page==='edit'){draft.push(id);drawPhotos()}
 else Device.remove(id)
}
function drawPhotos(){
 const container=document.getElementById('photos')
 if(!container)return
 container.replaceChildren()
 draft.forEach((id,i)=>{
   const img=image(id)
   img.onclick=()=>showPhoto(id)
   container.append(div('row',img,btn(i?'☆':'★',()=>{draft.unshift(...draft.splice(i,1));drawPhotos()},'',i?'Make main photo':'Main photo'),...controls(draft,i,drawPhotos),btn('×',()=>{draft.splice(i,1);drawPhotos()},'danger','Delete')))
 })
 container.append(div('row',btn('Camera',()=>Device.pick(true)),btn('Photo library',()=>Device.pick(false))))
}
function edit(){
 const item=selected()||{statusRaw:filter==='Wanted'?'wanted':'owned'}
 const inputs=new Map()
 draft=item.id?photos(iid).map(p=>p.id):[]
 iconTarget=null
 function save(){
   if(iid&&!selected())return go('items')
   const values=[]
   for(const [f,node] of inputs){
     let x=node.value.trim()
     if(f.key==='name'&&!x){node.focus();return alert(t('Enter a name.'))}
     if(['price','number'].includes(f.typeRaw)&&x){
       x=x.replace(',','.')
       if(!Number.isFinite(Number(x))){node.focus();return alert(label(f)+' — '+t('Number'))}
     }
     if(!f.deletedAt)values.push([f,x])
   }
   const saved=item.id?item:create('items',{collectionId:cid,statusRaw:item.statusRaw})
   if(!item.id){
     setStatus(saved,item.statusRaw)
     const total=fields(cid).find(f=>f.key==='totalInSet')
     if(total&&!total.isEnabled&&current().totalInSet!=null)writeValue(saved,total,current().totalInSet)
   }
   values.forEach(([f,x])=>setValue(saved,f,x))
   const old=photos(saved.id)
   old.filter(p=>!draft.includes(p.id)).forEach(erase)
   draft.forEach((id,sortOrder)=>{
     const p=old.find(p=>p.id===id)
     if(p)update(p,{sortOrder})
     else{create('photos',{itemId:saved.id,sortOrder},id);db.uploads[id]=true}
   })
   update(saved,{updatedAt:now()});persist();iid=saved.id;go('detail')
 }
 header(t(iid?'Edit item':'Add item'),btn('Save',save,'primary'))
 const panel=div('panel')
 main.append(panel)
 for(const f of enabled()){
   let node,x=raw(item,f),type=f.typeRaw
   if(type==='photo'){
     node=div('');node.id='photos'
     panel.append(el('b','',t('Photos')),node,para('The first photo you add becomes the main photo.'));drawPhotos();continue
   }
   if(type==='dropdown'){
     const options=f.key==='status'?['Owned','Wanted']:['',...f.dropdownOptions]
     if(!options.includes(x))options.push(x)
     node=select(options,x,null,options.map(y=>y||'Not set'))
   }else if(type==='bool')node=select(['','true','false'],String(x),null,['Not set','Yes','No'])
   else{
     node=input(x,['date','longText'].includes(type)?type:'text')
     if(['number','price'].includes(type))node.inputMode='decimal'
   }
   inputs.set(f,node)
   panel.append(el('label','',label(f),node))
   if(f.key==='totalInSet')panel.append(para('Used for every item. Changing it updates the whole set.'))
 }
 panel.append(btn('Save',save,'primary full'))
}
function custom(f){
 const name=input(f?.label||'','text','Name')
 const choices=input(f?.dropdownOptions.join('\n')||'','longText','Options')
 const wrap=el('label','',t('Options')+' (1 / line)',choices)
 const type=select(['text','longText','number','date','bool','dropdown','price'],f?.typeRaw||'text',v=>wrap.hidden=v!=='dropdown',['Text','Long text','Number','Date','Yes/No','Dropdown','Price'])
 type.disabled=!!f;type.onchange()
 const d=modal(f?'Rename':'Add field',el('label','',t('Name'),name),el('label','',t('Type'),type),wrap,btn('Save',()=>{
   const title=name.value.trim()
   if(!title)return alert(t('Enter a name.'))
   const dropdownOptions=type.value==='dropdown'?[...new Set(choices.value.split('\n').map(s=>s.trim()).filter(Boolean))]:[]
   if(type.value==='dropdown'&&!dropdownOptions.length)return choices.focus()
   const data={label:title,dropdownOptions}
   if(f)update(f,data)
   else{
     const base=title.toLowerCase().replace(/[^\p{L}\p{N}]+(.)?/gu,(_,c)=>c?.toUpperCase()||'')||'field'
     let key=base,n=2
     while(db.fields.some(row=>row.collectionId===cid&&row.key===key))key=base+n++
     create('fields',{collectionId:cid,key,typeRaw:type.value,isEnabled:true,isBuiltIn:false,sortOrder:Math.max(-1,...fields(cid).map(x=>x.sortOrder))+1,...data})
   }
   persist();d.close();render()
 },'full primary'),f?btn('Delete',()=>{
   if(confirm(t('Delete')+' “'+f.label+'” + '+t('Values')+'?')){erase(f);persist();d.close();render()}
 },'danger full'):null)
}
function toggle(value,fn,title){
 const b=input('','checkbox');b.checked=value;b.onchange=()=>fn(b.checked);b.setAttribute('aria-label',title);return b
}
function configure(){
 header(t('Fields'),btn('Add field',()=>custom()))
 const fs=fields(cid),panel=div('panel')
 main.append(para('Turning a field off hides it. The saved values stay, and they come back when you turn the field on again. Name is always on.'),panel)
 fs.forEach((f,i)=>{
   const sw=toggle(f.isEnabled,isEnabled=>{update(f,{isEnabled});persist()},label(f))
   sw.disabled=f.key==='name'
   const text=f.isBuiltIn?div('grow',label(f)):btn(f.label+' ✎',()=>custom(f),'grow')
   panel.append(div('row',text,sw,...controls(fs,i,()=>{
     fs.forEach((row,sortOrder)=>update(row,{sortOrder}));persist();render()
   })))
 })
}
function localhostButton(url,message){
 if(!Device.isAndroidEmulator())return null
 return btn('Use localhost',()=>{
   url.value='http://10.0.2.2/collectorAPI/'
   message.textContent='Tap Test connection to check the server.'
 },'full')
}
function settings(){
 const url=input(db.server,'url','https://example.com'),key=input('','password','User key')
 key.autocomplete='off'
 const message=para(db.message||t(db.enabled?'Not synced yet.':'Sync is off.'));message.id='message'
 const sw=toggle(db.enabled,()=>{},t('Sync'))
 function apply(){
   if(busy){showStatus(t('Syncing…'));return false}
   try{
     const server=url.value.trim()?normalize(url.value):''
     if(sw.checked&&!server)throw Error('Enter a server URL.')
     const fresh=key.value.trim()
     if(sw.checked&&!fresh&&!Device.hasKey())throw Error(t('Enter a user key before syncing.'))
     if(sw.checked&&server.startsWith('http:')&&(!db.enabled||server!==db.server||fresh)&&!confirm('Sync with '+server+'? HTTP sends the key and data unencrypted.'))return false
     if(server!==db.server&&Device.hasKey()&&!fresh){
       const localMove=Device.isAndroidEmulator()&&/^https?:\/\/(localhost|127\.0\.0\.1|10\.0\.2\.2)\/collectorapi\/?$/i.test(db.server)&&server==='http://10.0.2.2/collectorAPI'
       if(!localMove)throw Error('Re-enter the user key for a different server.')
       if(!confirm('Use your saved key with the local server at '+server+'?'))return false
     }
     if(fresh||db.server!==server){
       if(db.cursor&&!confirm('Upload local collections to the new sync space?'))return false
       if(fresh&&!Device.setKey(fresh))throw Error('Could not save key')
       db.cursor=null
       for(const k of tables)for(const r of db[k])db.dirty[r.id]=true
       for(const p of live('photos'))if(Device.exists(p.id))db.uploads[p.id]=true
     }
     db.server=server;db.enabled=sw.checked;key.value=''
     if(!db.enabled)showStatus(t('Sync is off.'))
     persist();return true
   }catch(e){showStatus(e.message);return false}
 }
 header(t('Settings'),btn('Save',()=>{if(apply())go('home')},'primary'))
 main.append(div('panel',div('row',el('b','grow',t('Sync')),sw),para('Sync stays off until you turn it on. Your collections remain on this device either way.'),
 el('label','',t('Server URL'),url),localhostButton(url,message),el('label','',t('User key'),key),
 Device.hasKey()?para('A user key is saved on this device.'):null,
 message,btn('Test connection',async()=>{
   try{const r=JSON.parse(await request(normalize(url.value),'/api/alive'))
   message.textContent=r.status==='ok'?'Server reachable. Tap Sync now to save and sync.':'Server not ready'}catch(e){showStatus(e.message)}
 },'full'),btn('Sync now',()=>{if(!sw.checked){if(!confirm('Turn on sync and save these settings?'))return;sw.checked=true}if(apply()){clearTimeout(timer);if(db.enabled)sync();else showStatus(t('Turn on sync first.'))}},'primary full'),
 Device.hasKey()?btn('Remove saved key',()=>{if(!busy&&confirm(t('Remove saved key'))){Device.setKey('');db.enabled=false;showStatus(t('Sync is off.'));persist(false);render()}},'full danger'):null),
 btn('Collector · by RRZQ ↗',()=>Device.site(),'full'))
}
render()
activate()
