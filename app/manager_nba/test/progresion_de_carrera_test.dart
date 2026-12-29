import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/domain/eventos_de_carrera.dart';
import 'package:manager_nba/domain/progresion_de_carrera.dart';

/// Lo que hace que dos carreras no se parezcan. Estos tests son la vigilancia
/// del reparto que se pidió: lo normal es quedarse entre 77 y 86, pocos
/// llegan a 90, y pasar de 97 es rarísimo.
void main() {
  /// El pico de media en la NBA de una carrera entera, sin base de datos.
  int picoDeUnaCarrera(
      Random rng, OpcionDeEventoDeCarrera Function(EventoDeCarrera) elegir) {
    final talento = sortearTalento(rng);
    final longevidad = 0.9 + rng.nextDouble() * 0.25;
    var media = 38 + rng.nextInt(8);
    var techo = talento.techo;
    var pico = 0;
    var vieneDeLesion = false;
    final recientes = <String>[];
    for (var edad = 16; edad < 36; edad++) {
      if (edad >= 19) pico = max(pico, media);
      final evento = elegirEventoDeCarrera(
        rng,
        MomentoDeCarrera(
            enLaNba: edad >= 19,
            edad: edad,
            media: media,
            vieneDeLesion: vieneDeLesion),
        recientes: recientes,
      );
      recientes.insert(0, evento.clave);
      if (recientes.length > 7) recientes.removeLast();
      final d = elegir(evento).resolver(rng);
      final lesion = sortearLesion(
          rng: rng,
          edad: edad,
          fragilidad: talento.fragilidad,
          riesgoExtra: d.lesion);
      vieneDeLesion =
          lesion != null && lesion.gravedad != GravedadLesion.leve;
      techo =
          techoTrasEfecto(techo, d.techo, rng) - (lesion?.perdidaTecho ?? 0);
      media = mediaTrasUnAnoDeCarrera(
            media: media,
            techo: techo,
            nuevaEdad: edad + 1,
            edadPlenitud: talento.edadPlenitud,
            precocidad: talento.precocidad,
            factorLongevidad: longevidad,
            rng: rng,
            efectoMedia: d.media,
          ) -
          (lesion?.perdidaMedia ?? 0);
      techo = max(techo, media);
    }
    return pico;
  }

  final estrategias = <String, OpcionDeEventoDeCarrera Function(EventoDeCarrera)>{
    'siempre lo seguro': (e) => e.opcionPorDefecto,
    'siempre arriesgando': (e) => e.opciones.last,
  };
  for (final estrategia in estrategias.entries) {
    test('el reparto de techos es variado y difícil (${estrategia.key})', () {
      final rng = Random(20261228);
      const n = 20000;
      final picos = [
        for (var i = 0; i < n; i++) picoDeUnaCarrera(rng, estrategia.value),
      ];
      double parte(bool Function(int) f) => picos.where(f).length / n;

      expect(parte((p) => p < 80), inInclusiveRange(0.13, 0.24));
      expect(parte((p) => p >= 90), inInclusiveRange(0.11, 0.17));
      expect(parte((p) => p > 97), lessThan(0.003),
          reason: 'pasar de 97 tiene que ser rarísimo');
      expect(parte((p) => p > 97), greaterThan(0),
          reason: 'rarísimo, pero no imposible');
    });
  }

  test('una buena decisión no pasa del techo, ni rejuvenece a un veterano',
      () {
    final rng = Random(1);
    for (var i = 0; i < 500; i++) {
      int crecer(int media, int edad) => mediaTrasUnAnoDeCarrera(
            media: media,
            techo: 82,
            nuevaEdad: edad,
            edadPlenitud: 26,
            precocidad: 1,
            factorLongevidad: 1,
            rng: rng,
            efectoMedia: 4,
          );
      expect(crecer(80, 24), lessThanOrEqualTo(82));
      expect(crecer(80, 29), lessThanOrEqualTo(82));
      expect(crecer(80, 34), lessThanOrEqualTo(80));
    }
  });

  test('solo las lesiones graves dejan huella', () {
    final rng = Random(3);
    final vistas = <GravedadLesion>{};
    for (var i = 0; i < 5000; i++) {
      final l = sortearLesion(rng: rng, edad: 28, fragilidad: 1.2);
      if (l == null) continue;
      vistas.add(l.gravedad);
      expect(l.partidosBaja, inInclusiveRange(1, 81));
      expect(l.perdidaMedia > 0, l.gravedad == GravedadLesion.grave);
      expect(l.perdidaTecho > 0, l.gravedad == GravedadLesion.grave);
    }
    expect(vistas, GravedadLesion.values.toSet());
  });

  test('sin lesiones tampoco se juegan siempre los 82', () {
    final rng = Random(5);
    double jugados(int edad) {
      final anos = [
        for (var i = 0; i < 2000; i++)
          82 - descansosDeLaTemporada(rng: rng, edad: edad),
      ];
      expect(anos.toSet().length, greaterThan(5));
      expect(anos.where((p) => p == 82).length, lessThan(400));
      expect(anos.reduce(min), greaterThanOrEqualTo(66));
      return anos.reduce((a, b) => a + b) / anos.length;
    }

    expect(jugados(24), closeTo(78, 1));
    expect(jugados(37), lessThan(jugados(24) - 2));
  });
}
