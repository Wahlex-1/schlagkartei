{{flutter_js}}
{{flutter_build_config}}

// CanvasKit from this server instead of www.gstatic.com: one connection less,
// works where Google is slow or blocked, and sends nothing to Google.
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
  onEntrypointLoaded: async (engineInitializer) => {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
    document.getElementById("laden")?.remove();
  },
});
