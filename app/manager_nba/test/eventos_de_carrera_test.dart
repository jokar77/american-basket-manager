import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/domain/eventos_de_carrera.dart';

void main() {
  test('las claves no se repiten ni rompen la lista separada por comas', () {
    final claves = catalogoDeEventosDeCarrera.map((e) => e.clave).toList();
    expect(claves.toSet(), hasLength(claves.length));
    for (final c in claves) {
      expect(c, matches(RegExp(r'^[a-z_]+$')));
    }
  });

  test('todos los eventos dejan elegir entre algo seguro y algo con riesgo',
      () {
    for (final e in catalogoDeEventosDeCarrera) {
      expect(e.opciones.length, inInclusiveRange(2, 3), reason: e.clave);
      expect(e.opciones.any((o) => o.riesgo == RiesgoOpcion.segura), isTrue,
          reason: e.clave);
      expect(e.opciones.any((o) => o.riesgo != RiesgoOpcion.segura), isTrue,
          reason: e.clave);
      for (final o in e.opciones) {
        expect(o.desenlaces.length, greaterThan(1),
            reason: '${e.clave}: ningún resultado puede estar cantado');
        if (o.riesgo == RiesgoOpcion.segura) {
          expect(o.desenlaces.every((d) => d.media >= -1 && d.lesion == 0),
              isTrue,
              reason: '${e.clave}: "segura" no puede salir muy mal');
        } else {
          expect(o.desenlaces.any((d) => d.media < 0 || d.lesion > 0), isTrue,
              reason: '${e.clave}: "arriesgada" tiene que poder salir mal');
        }
      }
    }
  });

  test('en cualquier momento de la carrera hay más eventos que memoria', () {
    for (var edad = 16; edad <= 44; edad++) {
      for (final media in [40, 60, 70, 78, 83, 88, 95]) {
        final momento = MomentoDeCarrera(
            enLaNba: edad >= 19, edad: edad, media: media);
        expect(
            catalogoDeEventosDeCarrera.where((e) => e.encaja(momento)).length,
            greaterThan(7),
            reason: 'edad $edad, media $media');
      }
    }
  });

  test('no repite un evento reciente ni saca uno fuera de lugar', () {
    final rng = Random(1);
    const veterano = MomentoDeCarrera(enLaNba: true, edad: 35, media: 80);
    for (var i = 0; i < 300; i++) {
      final e = elegirEventoDeCarrera(rng, veterano,
          recientes: ['reinventarse', 'verano']);
      expect(['reinventarse', 'verano'], isNot(contains(e.clave)));
      expect(e.nba, isNot(false));
      expect(e.edadMax, greaterThanOrEqualTo(35));
      expect(e.soloTrasLesion, isFalse);
    }
  });
}
