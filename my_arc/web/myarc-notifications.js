'use strict';
self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('notificationclick', event => {
  const data=event.notification.data;
  event.notification.close();
  if(!data || typeof data.user !== 'string' || typeof data.key !== 'string') return;
  event.waitUntil((async()=>{
    const cache=await caches.open('myarc-notification-actions-v1');
    const action=event.action === 'done' ? 'done' : event.action === 'snooze' ? 'snooze' : 'open';
    const stamp=Date.now();
    const receipt=new URL(`notification-events/${stamp}-${crypto.randomUUID()}`, self.registration.scope);
    await cache.put(receipt,new Response(JSON.stringify({...data,action,at:stamp}),{headers:{'Content-Type':'application/json'}}));
    if(action !== 'open') return;
    const target=new URL(data.targetUrl || '../',self.registration.scope);
    if(target.origin !== self.location.origin) return;
    const windows=await self.clients.matchAll({type:'window',includeUncontrolled:true});
    const tab=windows.find(w=>new URL(w.url).pathname === target.pathname);
    if(tab) await tab.focus(); else await self.clients.openWindow(target.href);
  })());
});
