(() => {
  'use strict';
  const base = new URL('.', document.currentScript.src);
  let registration;
  window.myArcNotifySupported = window.isSecureContext && 'Notification' in window && 'serviceWorker' in navigator;
  const getRegistration = async () => {
    if (!registration) registration = navigator.serviceWorker.register(new URL('myarc-notifications.js',base), {scope: new URL('notifications/', base).pathname});
    const reg = await registration;
    if (!reg.active) {
      const installing = reg.installing || reg.waiting;
      if (installing) await new Promise((resolve, reject) => {
        const timeout = setTimeout(() => reject(new Error('Notification worker did not activate')), 15000);
        const check = () => { if (installing.state === 'activated') {clearTimeout(timeout);resolve();} };
        installing.addEventListener('statechange', check); check();
      });
    }
    return reg;
  };
  window.myArcNotifyPermission = async () => {
    if(!window.myArcNotifySupported) return 'unsupported';
    const permission = await Notification.requestPermission();
    if(permission === 'granted') await getRegistration();
    return permission;
  };
  window.myArcNotify = async (title, body, payload) => {
    if(!window.myArcNotifySupported || Notification.permission !== 'granted') return false;
    const data = JSON.parse(payload);
    data.targetUrl = base.href;
    const reg = await getRegistration();
    await reg.showNotification(title, {
      body, tag: `${data.user}:${data.key}`, icon: new URL('icons/Icon-192.png',base).href,
      data,
      actions: (data.key.startsWith('habit:') || data.key.startsWith('task:')) ? [
        {action:'done',title:'✓ Хийлээ'}, {action:'snooze',title:'10 минутын дараа'}
      ] : [{action:'snooze',title:'10 минутын дараа'}],
    });
    return true;
  };
  window.myArcTakeActions = async (userId) => {
    if(!('caches' in window))return '[]';
    const cache=await caches.open('myarc-notification-actions-v1');
    const events=[];
    for(const request of await cache.keys()) {
      const response=await cache.match(request);
      try {
        const event=await response.json();
        if(event.user !== userId)continue;
        events.push({...event,receipt:request.url});
      } catch (_) { /* Never execute cached data. */ }
    }
    return JSON.stringify(events);
  };
  window.myArcAckAction = async (receipt) => {
    const cache=await caches.open('myarc-notification-actions-v1');
    await cache.delete(receipt);
  };
})();
