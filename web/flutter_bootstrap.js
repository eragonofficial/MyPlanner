{{flutter_js}}
{{flutter_build_config}}

const _rawSwVersion = {{flutter_service_worker_version}};
const _buildCacheVersion = _rawSwVersion || "20261130v6";

if (typeof window.fetch === "function") {
  const _nativeFetch = window.fetch.bind(window);
  window.fetch = function (input, init) {
    try {
      const rawUrl = typeof input === "string"
        ? input
        : (input && typeof input.url === "string" ? input.url : null);
      if (
        rawUrl &&
        !rawUrl.includes("?v=") &&
        !rawUrl.includes("&v=") &&
        (
          rawUrl.includes(".otf") ||
          rawUrl.includes(".ttf") ||
          rawUrl.includes("FontManifest") ||
          rawUrl.includes("AssetManifest") ||
          rawUrl.includes("assets/translations/")
        )
      ) {
        const parsed = new URL(rawUrl, window.location.href);
        if (parsed.origin === window.location.origin) {
          parsed.searchParams.set("v", String(_buildCacheVersion));
          const busted = parsed.toString();
          input = typeof input === "string" ? busted : new Request(busted, input);
        }
      }
    } catch (_) {}
    return _nativeFetch(input, init);
  };
}

if (
  window._flutter &&
  window._flutter.buildConfig &&
  Array.isArray(window._flutter.buildConfig.builds)
) {
  for (const build of window._flutter.buildConfig.builds) {
    if (build && typeof build.mainJsPath === "string" && !build.mainJsPath.includes("?v=")) {
      build.mainJsPath = build.mainJsPath + "?v=" + encodeURIComponent(_buildCacheVersion);
    }
    if (build && typeof build.mainWasmPath === "string" && !build.mainWasmPath.includes("?v=")) {
      build.mainWasmPath = build.mainWasmPath + "?v=" + encodeURIComponent(_buildCacheVersion);
    }
  }
}

_flutter.loader.load({
  serviceWorkerSettings: {
    serviceWorkerVersion: _rawSwVersion
  }
});
