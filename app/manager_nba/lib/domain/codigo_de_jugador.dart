/// El código fijo de un jugador o entrenador en los datos del juego.
///
/// Los que están en activo salen con un nombre inventado, y el juego no
/// lleva dentro el de verdad: en su lugar guarda este código, que une sus
/// ficheros de datos (contrato, dorsal, carrera...). Se calcula del nombre,
/// así que sabiendo cómo se llama alguien se le encuentra siempre, pero del
/// código no se saca el nombre. Ver `tool/jugador.py`, que hace la misma
/// cuenta: si cambia aquí, tiene que cambiar allí.
///
/// Da igual con tildes o sin ellas, en mayúsculas o con puntos.
String codigoDe(String nombre) {
  var h = 0x811c9dc5; // FNV-1a de 32 bits
  for (final c in _soloLetras(nombre).codeUnits) {
    h ^= c;
    // Por mitades: en la web un producto de 32x25 bits pierde precisión.
    h = ((h & 0xffff) * 0x01000193 +
            ((((h >> 16) * 0x01000193) & 0xffff) * 0x10000)) %
        0x100000000;
  }
  return '$_prefijo${h.toRadixString(16).padLeft(8, '0')}';
}

bool esCodigo(String texto) => texto.startsWith(_prefijo);

const _prefijo = 'J-';

const _sinTilde = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a', //
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', 'ė': 'e', 'ē': 'e', 'ę': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', 'ī': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o', 'ø': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ū': 'u', 'ý': 'y',
  'ć': 'c', 'č': 'c', 'ç': 'c', 'đ': 'd', 'ģ': 'g', 'ğ': 'g', 'ķ': 'k',
  'ļ': 'l', 'ł': 'l', 'ñ': 'n', 'ń': 'n', 'ň': 'n', 'ņ': 'n', 'ř': 'r',
  'š': 's', 'ş': 's', 'ș': 's', 'ś': 's', 'ț': 't', 'ţ': 't',
  'ž': 'z', 'ź': 'z', 'ż': 'z',
};

String _soloLetras(String nombre) {
  final salida = StringBuffer();
  for (final letra in nombre.toLowerCase().split('')) {
    final limpia = _sinTilde[letra] ?? letra;
    final c = limpia.codeUnitAt(0);
    if (limpia.length == 1 && c >= 0x61 && c <= 0x7a) salida.write(limpia);
  }
  return salida.toString();
}
