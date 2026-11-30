{{flutter_js}}
{{flutter_build_config}}

const _rawSwVersion = {{flutter_service_worker_version}};
const _buildCacheVersion = _rawSwVersion || "20261130v4";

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
