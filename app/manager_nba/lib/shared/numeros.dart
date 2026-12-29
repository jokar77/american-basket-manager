/// 32292 -> "32.292". Los totales de carrera son números largos.
String conSeparadores(int valor) {
  final texto = valor.toString();
  final partes = <String>[];
  for (var i = texto.length; i > 0; i -= 3) {
    partes.insert(0, texto.substring(i - 3 < 0 ? 0 : i - 3, i));
  }
  return partes.join('.');
}
