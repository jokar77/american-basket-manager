{{flutter_js}}
{{flutter_build_config}}

// El arranque de siempre, avisando si algo no se ha podido descargar (ver
// `falloDeCarga` en index.html).
_flutter.loader.load().catch(function (e) {
  console.error(e);
  window.falloDeCarga();
});
