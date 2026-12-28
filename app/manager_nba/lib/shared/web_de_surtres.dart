import 'web_de_surtres_nativo.dart'
    if (dart.library.js_interop) 'web_de_surtres_web.dart' as impl;

/// El camino de vuelta a la web del estudio, que enlaza este juego.
///
/// Solo existe si se ha llegado desde ella: la dirección se saca de la página
/// anterior, así que no hay que apuntarla aquí ni tocar nada si cambia. En
/// escritorio, en móvil y entrando directamente al juego, es null.
String? paginaDeSurtres() => impl.paginaDeSurtres();

/// Deja el juego y vuelve a la página de baloncesto. La partida ya está
/// guardada: se guarda sola a cada paso.
void volverASurtres() => impl.volverASurtres();

/// La página de baloncesto del sitio del que viene [anterior], o null si no es
/// la web del estudio: a una dirección cualquiera no se manda a nadie.
String? paginaDesde(String anterior) {
  final uri = Uri.tryParse(anterior);
  if (uri == null || !uri.hasAuthority) return null;
  final deSurtres = uri.scheme == 'https' &&
      RegExp(r'^(www\.)?surtres[a-z0-9-]*\.(cloud\.run|pages\.dev|com|es|games)$')
          .hasMatch(uri.host);
  final enPruebas = uri.scheme == 'http' && uri.host == 'localhost';
  if (!deSurtres && !enPruebas) return null;
  return '${uri.origin}/baloncesto.html';
}
