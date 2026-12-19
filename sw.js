/* Service worker Report Rizki: jaringan jelek halaman tampil dari
   cache, jaringan bagus network-first supaya versi baru masuk. */
var CACHE='rr-shell-v1';
self.addEventListener('install',function(e){
  e.waitUntil(caches.open(CACHE).then(function(c){
    return c.addAll(['./','./index.html']).catch(function(){});
  }).then(function(){return self.skipWaiting()}));
});
self.addEventListener('activate',function(e){
  e.waitUntil(caches.keys().then(function(keys){
    return Promise.all(keys.map(function(k){return k===CACHE?null:caches.delete(k)}));
  }).then(function(){return self.clients.claim()}));
});
self.addEventListener('fetch',function(e){
  var req=e.request;
  if(req.method!=='GET')return;
  var url=new URL(req.url);
  if(url.origin!==self.location.origin)return;
  if(req.mode==='navigate'||/index\.html$/.test(url.pathname)||url.pathname.endsWith('/')){
    e.respondWith(fetch(req).then(function(res){
      var copy=res.clone();
      caches.open(CACHE).then(function(c){c.put('./index.html',copy)}).catch(function(){});
      return res;
    }).catch(function(){
      return caches.match('./index.html').then(function(r){return r||caches.match('./')});
    }));
  }
});
