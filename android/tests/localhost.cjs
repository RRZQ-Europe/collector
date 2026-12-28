const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict')
const ui=fs.readFileSync(__dirname+'/../app/src/main/assets/ui.js','utf8')
const source=ui.slice(ui.indexOf('function localhostButton'),ui.indexOf('function settings()'))
for(const emulator of [false,true]){
 let calls=0
 const url={value:'https://example.org'}
 const button=vm.runInNewContext(source+'\nlocalhostButton(url,{})',{
   url,Device:{isAndroidEmulator:()=>emulator},btn:(label,click)=>{calls++;return {label,click}}
 })
 assert.equal(calls,Number(emulator))
 assert.equal(url.value,'https://example.org')
 if(emulator){
   assert.equal(button.label,'Use localhost')
   button.click()
   assert.equal(url.value,'http://10.0.2.2/collectorAPI/')
 }else assert.equal(button,null)
}
console.log('Both device branches passed')
