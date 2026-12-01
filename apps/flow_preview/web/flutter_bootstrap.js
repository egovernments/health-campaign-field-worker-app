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

// CanvasKit from this build (copied in by --no-web-resources-cdn), resolved
// against <base href>, instead of www.gstatic.com.
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
});
