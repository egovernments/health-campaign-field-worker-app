{{flutter_js}}
{{flutter_build_config}}

// Not Flutter's own service worker (--pwa-strategy=none): it serves cached
// builds first, and the preview, embedded in the campaign console, must show
// a newly deployed build on the next load. flow_preview_sw.js is network
// first instead: online it always loads the newest build and data; offline
// it runs from what was last loaded (see that file).
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.register('flow_preview_sw.js').catch((e) => {
    console.warn('Flow preview: offline support unavailable:', e);
  });
}

// Installable app (PWA): keep the browser's install prompt, which it only
// offers when the manifest and service worker qualify.
window.addEventListener('beforeinstallprompt', (e) => {
  window.flowPreviewInstallPrompt = e;
});

// Renderer: always CanvasKit (WebGL), on phones too. The build is "auto",
// which on mobile browsers picks Flutter's HTML renderer instead; that one
// cannot paint BlendMode.clear (the Lottie download and loader animations
// use it), throws on every frame, and the page froze whenever such a popup
// opened. ?renderer=html or ?renderer=canvaskit overrides it, and this
// browser remembers the choice; ?renderer=auto forgets it.
const RENDERER_KEY = 'flowPreview.renderer';
const rendererParam = new URLSearchParams(location.search).get('renderer');
try {
  if (rendererParam === 'html' || rendererParam === 'canvaskit') {
    localStorage.setItem(RENDERER_KEY, rendererParam);
  } else if (rendererParam === 'auto') {
    localStorage.removeItem(RENDERER_KEY);
  }
} catch (e) {}
let renderer = 'canvaskit';
try {
  renderer = localStorage.getItem(RENDERER_KEY) || 'canvaskit';
} catch (e) {}

// If the browser drops the WebGL context, CanvasKit stops drawing and the
// page looks frozen at its last frame. Say so on screen, where a phone user
// can see it (no remote console needed). CanvasKit draws on an
// OffscreenCanvas that is not in the page, so the listener goes on every
// canvas that gets a WebGL context.
function flowPreviewWebglLost() {
  console.warn('Flow preview: WebGL context lost; the screen stops updating.');
  try {
    localStorage.setItem('flowPreview.webglLostAt', new Date().toISOString());
  } catch (e) {}
  const show = () => {
    if (document.getElementById('flow-preview-webgl-lost')) return;
    const note = document.createElement('div');
    note.id = 'flow-preview-webgl-lost';
    note.setAttribute('role', 'alert');
    note.style.cssText = 'position:fixed;left:0;right:0;top:0;' +
      'z-index:2147483647;padding:12px 16px;background:#b91900;color:#fff;' +
      'font:15px/1.4 sans-serif';
    note.textContent = 'The browser stopped the graphics (WebGL context ' +
      'lost). Reload the page to continue.';
    document.body.appendChild(note);
  };
  if (document.body) show(); else addEventListener('DOMContentLoaded', show);
}
for (const C of [window.HTMLCanvasElement, window.OffscreenCanvas]) {
  if (!C || !C.prototype.getContext) continue;
  const getContext = C.prototype.getContext;
  C.prototype.getContext = function (type, ...rest) {
    const ctx = getContext.call(this, type, ...rest);
    if (ctx && /webgl/.test(type) && !this.__flowPreviewLostHook) {
      this.__flowPreviewLostHook = true;
      this.addEventListener('webglcontextlost', flowPreviewWebglLost);
    }
    return ctx;
  };
}

// CanvasKit from this build (copied in by --no-web-resources-cdn), resolved
// against <base href>, instead of www.gstatic.com.
// The build is "auto" (both renderers), so the loader cannot be told which
// one; the engine reads window.flutterWebRenderer at start instead.
window.flutterWebRenderer = renderer;
// For an "auto" build the loader leaves CanvasKit to the engine, which only
// asks for it once main.dart.js has downloaded and started: two big
// downloads one after the other. Marked as a CanvasKit build, the loader
// fetches CanvasKit (the right variant for this browser) alongside
// main.dart.js, and the engine uses that copy.
if (renderer === 'canvaskit') {
  _flutter.buildConfig.builds = _flutter.buildConfig.builds.map((b) =>
    b.renderer === 'auto' ? Object.assign({}, b, { renderer: 'canvaskit' }) : b);
}
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
});
