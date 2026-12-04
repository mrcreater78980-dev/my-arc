const {test}=require('node:test');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const {webcrypto}=require('node:crypto');

function setup(){
  const handlers={},store=new Map(),opened=[];
  const self={registration:{scope:'https://example.test/my-arc/notifications/'},location:{origin:'https://example.test'},
    skipWaiting:async()=>{},addEventListener:(type,handler)=>handlers[type]=handler,
    clients:{matchAll:async()=>[],openWindow:async url=>opened.push(url)}};
  const caches={open:async()=>({put:async(key,response)=>store.set(String(key),await response.json())})};
  vm.runInNewContext(readFileSync(path.join(__dirname,'../web/myarc-notifications.js'),'utf8'),{self,caches,URL,Response,crypto:webcrypto,Date});
  const click=async(action,data)=>{
    let pending;
    handlers.notificationclick({action,notification:{data,close:()=>{}},waitUntil:value=>pending=value});
    if(pending)await pending;
  };
  return {store,opened,click};
}
test('habit completion is stored without opening the app',async()=>{
  const worker=setup();await worker.click('done',{user:'user-a',key:'habit:7',targetUrl:'https://example.test/my-arc/'});
  assert.equal(worker.store.size,1);
  const action=[...worker.store.values()][0];
  assert.equal(action.action,'done');assert.equal(action.user,'user-a');assert.equal(action.key,'habit:7');
  assert.equal(worker.opened.length,0);
});
test('snooze stores a timestamp and does not pretend to schedule a closed browser alarm',async()=>{
  const worker=setup();await worker.click('snooze',{user:'user-a',key:'skill:4'});
  assert.equal([...worker.store.values()][0].action,'snooze');
  assert.equal(typeof [...worker.store.values()][0].at,'number');
  assert.equal(worker.opened.length,0);
});
test('tap opens the correct app and rejects a cross-origin navigation payload',async()=>{
  const worker=setup();await worker.click('',{user:'a',key:'letter:1',targetUrl:'https://example.test/my-arc/'});
  assert.deepEqual(worker.opened,['https://example.test/my-arc/']);
  await worker.click('',{user:'a',key:'letter:2',targetUrl:'https://attacker.test/'});
  assert.equal(worker.opened.length,1);
});
test('malformed payloads are ignored',async()=>{
  const worker=setup();await worker.click('done',{key:'habit:1'});
  assert.equal(worker.store.size,0);
});
