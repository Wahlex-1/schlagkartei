{{flutter_js}}
{{flutter_build_config}}

// Where this script lies, main.dart.js lies too.
const appBase = new URL(".", document.currentScript.src).href;
// infra/version_web.py fills these in for the image (ADR-128); empty: next to index.html.
const engineBase = "";
const assetBase = "";

// CanvasKit from this server instead of www.gstatic.com: one connection less,
// works where Google is slow or blocked, and sends nothing to Google.
const config = {
  entrypointBaseUrl: appBase,
  canvasKitBaseUrl: engineBase + "canvaskit/",
  ...(assetBase && { assetBase }),
};
_flutter.loader.load({
  config,
  onEntrypointLoaded: async (engineInitializer) => {
    const appRunner = await engineInitializer.initializeEngine(config); // the loader does not pass it on
    await appRunner.runApp();
    document.getElementById("laden")?.remove();
  },
});
