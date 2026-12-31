import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/domain/eventos_de_carrera.dart';
import 'package:manager_nba/i18n/textos.dart';

void main() {
  test('el contexto real limita y prioriza sus eventos, sin saltarse memoria', () {
    const normal = MomentoDeCarrera(enLaNba: true, edad: 25, media: 87);
    final contextuales = catalogoDeEventosDeCarrera
        .where((e) => e.contexto != null)
        .toList();
    expect(contextuales, hasLength(ContextoEventoJugador.values.length));
    for (final e in contextuales) {
      expect(e.encaja(normal), isFalse);
      final momento = MomentoDeCarrera(
        enLaNba: true, edad: 25, media: 87, contextos: {e.contexto!},
      );
      expect(e.encaja(momento), isTrue);
      final rng = Random(41);
      var apariciones = 0;
      for (var i = 0; i < 100; i++) {
        final elegido = elegirEventoDeCarrera(rng, momento);
        if (elegido.clave == e.clave) apariciones++;
        expect(elegido.contexto == null || elegido.contexto == e.contexto,
            isTrue);
        expect(elegirEventoDeCarrera(rng, momento, recientes: [e.clave]).clave,
            isNot(e.clave));
      }
      expect(apariciones, greaterThan(40), reason: e.clave);
    }
  });

  test('los siete idiomas cubren todos los títulos, opciones y desenlaces', () {
    for (final idioma in Idioma.values) {
      final mapa = textosDe(idioma).eventosContextoJugador;
      final eventos = catalogoDeEventosDeCarrera.where((e) => e.contexto != null);
      expect(mapa.keys.toSet(), eventos.map((e) => e.clave).toSet());
      for (final evento in eventos) {
        final traduccion = mapa[evento.clave]!;
        expect(traduccion.titulo, isNotEmpty);
        expect(traduccion.descripcion, isNotEmpty);
        expect(traduccion.opciones, hasLength(evento.opciones.length));
        expect(traduccion.desenlaces, hasLength(evento.opciones.length));
        for (var i = 0; i < evento.opciones.length; i++) {
          expect(traduccion.opciones[i], isNotEmpty);
          expect(traduccion.desenlaces[i], hasLength(evento.opciones[i].desenlaces.length));
          expect(traduccion.desenlaces[i].every((d) => d.isNotEmpty), isTrue);
        }
      }
    }
  });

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
