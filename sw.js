// Burner Games : garde l'app sur l'appareil pour qu'elle marche sans réseau.
var CACHE = "burner-games-20261213-123227";
var FILES = ["./", "./manifest.webmanifest", "./icon-180.png", "./icon-192.png", "./icon-512.png", "./img/bag.webp", "./img/ball.webp", "./img/bomb.webp", "./img/cape.webp", "./img/diamond.webp", "./img/heart.webp", "./img/logo.webp", "./img/mime.webp", "./img/seven.webp", "./img/shield.webp", "./img/slot.webp", "./img/snow.webp", "./img/target.webp", "./img/heart1.webp", "./img/ball1.webp", "./img/shield20.webp", "./img/noball10.webp"];
function clean(res) {
  if (!res || !res.redirected) return Promise.resolve(res);
  return res.blob().then(function (b) { return new Response(b, { status: res.status, statusText: res.statusText, headers: res.headers }); });
}
function store(key, res) {
  return clean(res).then(function (r) { return caches.open(CACHE).then(function (c) { return c.put(key, r.clone()); }).then(function () { return r; }); });
}
self.addEventListener("install", function (e) {
  e.waitUntil(Promise.all(FILES.map(function (f) { return fetch(f, { cache: "reload" }).then(function (r) { return store(f, r); }); })).then(function () { return self.skipWaiting(); }));
});
self.addEventListener("activate", function (e) {
  e.waitUntil(caches.keys().then(function (ks) { return Promise.all(ks.filter(function (k) { return k !== CACHE; }).map(function (k) { return caches.delete(k); })); }).then(function () { return self.clients.claim(); }));
});
self.addEventListener("fetch", function (e) {
  var req = e.request; if (req.method !== "GET") return;
  if (req.url.indexOf("version.json") !== -1) return; /* toujours en direct */
  if (req.mode === "navigate") {
    /* réseau d'abord, mais pas plus de 3 s (wifi sans internet) : sinon la copie gardée sur la tablette */
    var cached = function () { return caches.match("./").then(clean); };
    var net = fetch(req, { cache: "no-store" }).then(function (r) { return r.ok ? store("./", r) : r; });
    var slow = new Promise(function (ok) { setTimeout(ok, 3000); }).then(cached);
    e.respondWith(Promise.race([net.catch(cached), slow]).then(function (r) { return r || net.catch(cached); }));
    return;
  }
  e.respondWith(caches.match(req).then(function (hit) {
    return hit || fetch(req).then(function (r) {
      if (r.ok || r.type === "opaque") { var c = r.clone(); caches.open(CACHE).then(function (ca) { ca.put(req, c); }); }
      return r;
    });
  }));
});
