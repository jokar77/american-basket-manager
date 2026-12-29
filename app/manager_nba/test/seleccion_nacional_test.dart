import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/domain/rutas_juveniles.dart';
import 'package:manager_nba/domain/seleccion_nacional.dart';

void main() {
  test('tras el Mundial y los Juegos hay dos veranos sin torneo', () {
    for (final anio in [2027, 2031, 2035, 2039, 2043, 2047]) {
      expect(torneoDelVerano(anio), TorneoSeleccion.mundial);
      expect(torneoDelVerano(anio + 1), TorneoSeleccion.juegos);
      expect(torneoDelVerano(anio + 2), isNull);
      expect(torneoDelVerano(anio + 3), isNull);
    }
  });

  double parte(String pais, int media, TorneoSeleccion torneo,
      bool Function(PuestoSeleccion) f) {
    final rng = Random(9);
    const n = 4000;
    var si = 0;
    for (var i = 0; i < n; i++) {
      if (f(jugarTorneoDeSeleccion(
          pais: pais, media: media, torneo: torneo, rng: rng))) {
        si++;
      }
    }
    return si / n;
  }

  bool medalla(PuestoSeleccion p) => medallas.contains(p);
  bool oro(PuestoSeleccion p) => p == PuestoSeleccion.oro;

  test('una selección fuerte gana más, y una estrella se nota', () {
    const mundial = TorneoSeleccion.mundial;
    expect(parte('USA', 90, mundial, oro), inInclusiveRange(0.35, 0.8));
    expect(parte('ESP', 85, mundial, medalla), inInclusiveRange(0.15, 0.55));
    expect(parte('MEX', 78, mundial, medalla), lessThan(0.05));
    expect(parte('SVN', 95, mundial, medalla),
        greaterThan(parte('SVN', 78, mundial, medalla) + 0.15));
  });

  test('con nivel de sobra te llaman, y sin él no', () {
    final rng = Random(2);
    for (final pais in rutasJuveniles.keys) {
      final minimo = mediaParaSerConvocado(pais);
      expect(minimo, inInclusiveRange(68, 90), reason: pais);
      expect(
          teConvocan(
              pais: pais,
              media: minimo + 1,
              torneo: TorneoSeleccion.mundial,
              rng: rng),
          isTrue);
      expect(
          teConvocan(
              pais: pais,
              media: minimo - 3,
              torneo: TorneoSeleccion.mundial,
              rng: rng),
          isFalse);
    }
  });
}
