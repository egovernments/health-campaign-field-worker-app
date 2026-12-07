// Offline support for the flow preview.
//
// Network first, cache as fallback, for everything below: when online the
// page always gets the newest build and fresh data (the preview is embedded
// in the campaign console and must show a new deployment on the next load);
// offline it runs from what was last loaded.
//
// - App files (index.html, main.dart.js, CanvasKit, sqlite3.wasm, assets,
//   fonts): cached as they load; the core ones are fetched at install.
// - Read-only DIGIT searches the app makes (localisation, MDMS, project,
//   staff, boundary, facility and product searches): POST requests, cached
//   under their URL and body without RequestInfo (token, timestamp). Writes
//   (_create, _update, sign-in, sync, ID dispatch) are never cached.
//
// Records, the oplog and the session are in the browser database (SQLite in
// a web worker, kept in OPFS or IndexedDB), not here.

const CACHE = 'flow-preview-v2';

const CORE = [
  './',
  'index.html',
  'flutter_bootstrap.js',
  'flutter.js',
  'main.dart.js',
  'manifest.json',
  'favicon.png',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
  'icons/Icon-maskable-192.png',
  'icons/Icon-maskable-512.png',
  'icons/apple-touch-icon.png',
  'sqlite3.wasm',
  'drift_worker.js',
  'canvaskit/canvaskit.js',
  'canvaskit/canvaskit.wasm',
  'canvaskit/chromium/canvaskit.js',
  'canvaskit/chromium/canvaskit.wasm',
  'assets/AssetManifest.bin.json',
  'assets/AssetManifest.bin',
  'assets/AssetManifest.json',
  'assets/FontManifest.json',
  'assets/fonts/MaterialIcons-Regular.otf',
  'assets/animated_json/download_animation.json',
];

const READ_ONLY_POST = new RegExp(
  '/(localization/messages/v1/_search' +
    '|egov-mdms-service/v[12]/_search' +
    '|boundary-service/[^?]*_search' +
    '|health-project/(v1|staff/v1|facility/v1|resource/v1)/_search' +
    '|facility/v1/_search' +
    '|product/variant/v1/_search)'
);

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) =>
      Promise.allSettled(
        CORE.map((u) => cache.add(new Request(u, { cache: 'reload' })))
      )
    )
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k)))
      )
      .then(() => self.clients.claim())
  );
});

async function networkFirst(request, cacheKey) {
  const cache = await caches.open(CACHE);
  try {
    const response = await fetch(request);
    if (response.ok || response.type === 'opaque') {
      cache.put(cacheKey, response.clone());
    }
    return response;
  } catch (e) {
    const cached = await cache.match(cacheKey);
    if (cached) return cached;
    throw e;
  }
}

/// For read-only data: the network if it answers within [ms], otherwise
/// the saved copy (a slow phone connection must not leave screens without
/// labels or configs). The network keeps going and refreshes the copy.
async function networkFirstWithin(request, cacheKey, ms) {
  const cache = await caches.open(CACHE);
  const network = fetch(request).then((response) => {
    if (response.ok) cache.put(cacheKey, response.clone());
    return response;
  });
  const cached = await cache.match(cacheKey);
  if (!cached) return network;
  return Promise.race([
    network.catch(() => cached),
    new Promise((resolve) => setTimeout(() => resolve(cached), ms)),
  ]);
}

/// A GET key for a read-only POST: its URL and body without RequestInfo.
async function postCacheKey(request) {
  let body = await request.clone().text();
  try {
    const json = JSON.parse(body);
    delete json.RequestInfo;
    body = JSON.stringify(json);
  } catch (e) {
    // Not JSON: use the body as it is.
  }
  const digest = await crypto.subtle.digest(
    'SHA-256',
    new TextEncoder().encode(request.url + '\n' + body)
  );
  const hex = Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  return new Request(self.registration.scope + '__api__/' + hex);
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = new URL(request.url);

  if (request.method === 'POST') {
    if (READ_ONLY_POST.test(url.pathname)) {
      event.respondWith(
        postCacheKey(request).then((key) => networkFirstWithin(request, key, 8000))
      );
    }
    return;
  }
  if (request.method !== 'GET') return;

  // The app page itself (any ?query or #route): the cached index.html.
  if (request.mode === 'navigate' && request.url.startsWith(self.registration.scope)) {
    event.respondWith(
      networkFirst(request, new Request(self.registration.scope + 'index.html'))
    );
    return;
  }
  // App files, and the fonts CanvasKit fetches for missing glyphs.
  if (
    request.url.startsWith(self.registration.scope) ||
    url.hostname === 'fonts.gstatic.com'
  ) {
    event.respondWith(networkFirst(request, request));
  }
});
