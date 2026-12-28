import 'package:web/web.dart' as web;

import 'web_de_surtres.dart' show paginaDesde;

const _clave = 'pagina_de_surtres';

/// Se apunta en la sesión para que siga ahí si se recarga el juego.
String? paginaDeSurtres() {
  final pagina = paginaDesde(web.document.referrer);
  try {
    if (pagina != null) web.window.sessionStorage.setItem(_clave, pagina);
    return pagina ?? web.window.sessionStorage.getItem(_clave);
  } catch (_) {
    return pagina; // sin almacenamiento (navegación privada estricta)
  }
}

void volverASurtres() {
  final pagina = paginaDeSurtres();
  if (pagina != null) web.window.location.assign(pagina);
}
