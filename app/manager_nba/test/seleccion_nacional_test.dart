import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/domain/rutas_juveniles.dart';
import 'package:manager_nba/domain/seleccion_nacional.dart';

void main() {
  test('cada ronda aumenta la prima y los continentales pagan la mitad', () {
    const resultados = [
      PuestoSeleccion.grupos, PuestoSeleccion.cuartos, PuestoSeleccion.cuarto,
      PuestoSeleccion.bronce, PuestoSeleccion.plata, PuestoSeleccion.oro,
    ];
    const premios = [2000000, 4000000, 6000000, 9000000, 12000000, 16000000];
    for (var i = 0; i < resultados.length; i++) {
      for (final torneo in TorneoSeleccion.values) {
        final internacional = torneo == TorneoSeleccion.mundial ||
            torneo == TorneoSeleccion.juegos;
        expect(primaSeleccionJugador(torneo, resultados[i]),
            internacional ? premios[i] : premios[i] ~/ 2);
      }
    }
  });


  test('el calendario es el real: uno libre de cada cuatro veranos', () {
    expect(torneoDelVerano(2027, 'ESP'), TorneoSeleccion.mundial);
    expect(torneoDelVerano(2028, 'ESP'), TorneoSeleccion.juegos);
    expect(torneoDelVerano(2029, 'ESP'), TorneoSeleccion.eurobasket);
    expect(torneoDelVerano(2029, 'ARG'), TorneoSeleccion.americup);
    expect(torneoDelVerano(2029, 'AUS'), TorneoSeleccion.asiaCup);
    expect(torneoDelVerano(2030, 'ESP'), isNull);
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
