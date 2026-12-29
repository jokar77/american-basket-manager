/// Cómo crece, se estanca y se rompe el jugador del Modo Carrera.
///
/// Está aparte de `progresion_repository.dart` a propósito. Aquella cuenta
/// mueve a cientos de jugadores a la vez y lo que importa es que la LIGA
/// quede equilibrada; aquí solo hay uno, y lo que importa es que dos
/// partidas no se parezcan. Por eso cada carrera nace con un talento
/// distinto y oculto, y el camino hasta él no es una línea recta.
///
/// El reparto se midió simulando miles de carreras (ver
/// `test/progresion_de_carrera_test.dart`, que lo vigila).
library;

import 'dart:math';

import 'progresion_repository.dart' show progresionAnualDeMedia;

/// Edad a la que empieza el declive, la misma que usa el resto de la liga.
const _edadDeclive = 31;

/// Lo que trae de fábrica un jugador de carrera. No se enseña NUNCA en la
/// interfaz: descubrirlo es el juego.
class TalentoDeCarrera {
  /// La media más alta a la que puede llegar.
  final int techo;

  /// La edad en la que alcanza su plenitud: 22 es un precoz, 29 un
  /// jugador de cocción lenta.
  final int edadPlenitud;

  /// Lo deprisa que se le nota de chaval. Va ligada a [edadPlenitud], y es
  /// lo que hace que un 19 añero espectacular no garantice nada.
  final double precocidad;

  /// Multiplicador del riesgo de lesión: 0,7 es de hierro, 1,4 de cristal.
  final double fragilidad;

  const TalentoDeCarrera({
    required this.techo,
    required this.edadPlenitud,
    required this.precocidad,
    required this.fragilidad,
  });
}

/// Cuantiles del techo: (proporción de carreras, techo). Entre dos puntos
/// se interpola. Los últimos tramos son finísimos porque pasar de 97 tiene
/// que ser algo que se cuenta, no algo que se espera.
const _cuantilesDeTecho = <(double, double)>[
  (0.00, 70),
  (0.05, 76),
  (0.15, 79),
  (0.41, 83),
  (0.67, 86),
  (0.84, 89),
  (0.950, 93),
  (0.993, 96),
  (0.9988, 97.4),
  (1.00, 99),
];

int _techoDesde(double u) {
  for (var i = 1; i < _cuantilesDeTecho.length; i++) {
    final (q0, t0) = _cuantilesDeTecho[i - 1];
    final (q1, t1) = _cuantilesDeTecho[i];
    if (u <= q1) return (t0 + (t1 - t0) * (u - q0) / (q1 - q0)).round();
  }
  return 99;
}

TalentoDeCarrera sortearTalento(Random rng) {
  final edadPlenitud = 22 + rng.nextInt(5) + rng.nextInt(4);
  return TalentoDeCarrera(
    techo: _techoDesde(rng.nextDouble()),
    edadPlenitud: edadPlenitud,
    precocidad:
        1.0 + (25.5 - edadPlenitud) * 0.07 + (rng.nextDouble() - 0.5) * 0.3,
    fragilidad: 0.7 + rng.nextDouble() * 0.7,
  );
}

/// La media tras un año, ya con el efecto de la decisión de la temporada.
///
/// Una buena decisión nunca pasa del techo, y a partir de los 31 solo puede
/// frenar la caída, no invertirla: sin ese freno bastaba con elegir siempre
/// "entrenar más" para llegar a los 38 igual que a los 28.
int mediaTrasUnAnoDeCarrera({
  required int media,
  required int techo,
  required int nuevaEdad,
  required int edadPlenitud,
  required double precocidad,
  required double factorLongevidad,
  required Random rng,
  int efectoMedia = 0,
}) {
  final limite = max(techo, media);

  if (nuevaEdad >= _edadDeclive) {
    final natural = progresionAnualDeMedia(
      media: media,
      potencial: techo,
      nuevaEdad: nuevaEdad,
      factorLongevidad: factorLongevidad,
      rng: rng,
    );
    final efecto = efectoMedia > 0 ? (efectoMedia + 1) ~/ 2 : efectoMedia;
    return min(media, natural + efecto).clamp(40, 99);
  }

  final int natural;
  if (nuevaEdad <= 19) {
    // De chaval se crece a lo bestia, pero no todos al mismo ritmo.
    final salto =
        (limite - media) * (0.20 + rng.nextDouble() * 0.24) * precocidad;
    natural = media + salto.round();
  } else if (nuevaEdad <= edadPlenitud) {
    final dado = rng.nextDouble();
    if (dado < 0.18) {
      natural = media; // Un año en blanco.
    } else {
      final quedan = edadPlenitud - nuevaEdad + 1;
      final explosion = dado > 0.93 ? 1.8 : 1.0;
      final fraccion =
          (0.35 + rng.nextDouble() * 1.1) / pow(quedan, 0.8) * explosion;
      natural = media + ((limite - media) * min(1.0, fraccion)).round();
    }
  } else {
    // Plenitud: se mueve poco, en cualquier dirección.
    natural = media + rng.nextInt(3) - 1;
  }
  return (natural + efectoMedia).clamp(40, limite);
}

/// Mueve el techo tras una decisión o una lesión. Bajar, baja siempre;
/// subir cuesta más cuanto más arriba estás.
int techoTrasEfecto(int techo, int efecto, Random rng) {
  if (efecto <= 0) return max(60, techo + efecto);
  var nuevo = techo;
  for (var i = 0; i < efecto; i++) {
    final probabilidad = nuevo >= 96
        ? 0.02
        : nuevo >= 88
            ? 0.25
            : 0.7;
    if (rng.nextDouble() < probabilidad) nuevo++;
  }
  return min(99, nuevo);
}

/// Lo seria que es una lesión. El `name` se guarda en la base.
enum GravedadLesion { leve, media, grave }

class LesionDeCarrera {
  final GravedadLesion gravedad;
  final int partidosBaja;

  /// Lo que se lleva para siempre. Solo las graves quitan algo.
  final int perdidaMedia;
  final int perdidaTecho;

  const LesionDeCarrera({
    required this.gravedad,
    required this.partidosBaja,
    this.perdidaMedia = 0,
    this.perdidaTecho = 0,
  });
}

/// ¿Te lesionas esta temporada? [riesgoExtra] es la probabilidad añadida
/// por una decisión arriesgada, y nunca se queda en un simple esguince.
LesionDeCarrera? sortearLesion({
  required Random rng,
  required int edad,
  required double fragilidad,
  double riesgoExtra = 0,
}) {
  final porEdad = edad > 30 ? 1 + (edad - 30) * 0.06 : 1.0;
  final factor = fragilidad * porEdad;
  final grave = 0.010 * factor + riesgoExtra * 0.18;
  final media = grave + 0.06 * factor + riesgoExtra * 0.82;
  final leve = media + 0.15 * factor;

  final dado = rng.nextDouble();
  if (dado < grave) {
    return LesionDeCarrera(
      gravedad: GravedadLesion.grave,
      partidosBaja: 50 + rng.nextInt(26),
      perdidaMedia: 1 + rng.nextInt(3),
      perdidaTecho: 1 + rng.nextInt(3),
    );
  }
  if (dado < media) {
    return LesionDeCarrera(
        gravedad: GravedadLesion.media, partidosBaja: 18 + rng.nextInt(25));
  }
  if (dado < leve) {
    return LesionDeCarrera(
        gravedad: GravedadLesion.leve, partidosBaja: 3 + rng.nextInt(12));
  }
  return null;
}

/// Los partidos sueltos que te pierdes sin estar lesionado: descansos,
/// golpes, un resfriado. Sin esto, todo año sin lesión —casi ocho de cada
/// diez— acababa en 82 clavados. Con la edad te reservan más.
int descansosDeLaTemporada({required Random rng, required int edad}) =>
    rng.nextInt(9) + rng.nextInt((edad - 30).clamp(0, 8) + 1);
