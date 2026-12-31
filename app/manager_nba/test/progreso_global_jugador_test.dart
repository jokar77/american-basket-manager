import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';

ResumenJugadorGlobal personaje(
  String id, {
  int edad = 25,
  int temporadas = 6,
  int puntos = 0,
  int anillos = 0,
  int ganancias = 0,
  bool retirado = false,
  String nacionalidad = 'ESP',
}) =>
    ResumenJugadorGlobal(
      id: id,
      apellido: 'Torres',
      posicion: 'PG',
      nacionalidad: nacionalidad,
      edad: edad,
      temporadas: temporadas,
      puntos: puntos,
      anillos: anillos,
      ganancias: ganancias,
      retirado: retirado,
    );

void main() {
  test('acumula personajes con el mismo apellido sin duplicar relecturas', () {
    final registro = RegistroJugadores();
    final a = personaje('A', puntos: 60000);
    registro.actualizar(a);
    registro.actualizar(a);
    registro.actualizar(personaje('B', puntos: 40000));
    expect(registro.total(MetricaLogroJugador.puntos), 100000);
    registro.actualizar(personaje('A', puntos: 65000, temporadas: 7));
    expect(registro.total(MetricaLogroJugador.puntos), 105000);
    expect(registro.carreras.length, 2);
  });

  test('los escalones se desbloquean y el siguiente tiene su propia barra', () {
    final registro = RegistroJugadores([
      personaje('A', puntos: 60000),
      personaje('B', puntos: 55000),
    ]);
    final puntos = progresoGlobalJugador(registro)
        .where((p) => p.metrica == MetricaLogroJugador.puntos)
        .toList();
    expect(puntos.map((p) => p.objetivo),
        [50000, 100000, 250000, 500000, 1000000]);
    expect(puntos.where((p) => p.conseguido).length, 2);
    final siguiente = proximosLogrosJugador(puntos).single;
    expect(siguiente.objetivo, 250000);
    expect(siguiente.fraccion, closeTo(0.46, 0.00001));
    expect(puntos.first.fraccion, 1.0);
    expect(puntos.map((p) => p.clave).toSet().length, puntos.length);
  });

  test('anillos y ganancias admiten objetivos muy superiores a una carrera',
      () {
    final registro = RegistroJugadores([
      personaje('A', ganancias: 4000000000, anillos: 25),
      personaje('B', ganancias: 2000000000, anillos: 26),
    ]);
    final globales = progresoGlobalJugador(registro);
    final anillos = globales.where((p) => p.metrica == MetricaLogroJugador.anillos);
    expect(proximosLogrosJugador(anillos).single.objetivo, 100);
    final dinero = globales.where((p) => p.metrica == MetricaLogroJugador.ganancias);
    expect(proximosLogrosJugador(dinero).single.objetivo, 10000000000);
    expect(registro.total(MetricaLogroJugador.ganancias), 6000000000);
  });

  test('las carreras terminadas y nacionalidades cuentan una sola vez', () {
    final registro = RegistroJugadores([
      personaje('A', retirado: true),
      personaje('B', retirado: true),
      personaje('C', nacionalidad: 'USA'),
    ]);
    expect(registro.total(MetricaLogroJugador.carreras), 2);
    expect(registro.total(MetricaLogroJugador.nacionalidades), 1);
    registro.actualizar(personaje('C', nacionalidad: 'USA', retirado: true));
    expect(registro.leyendas.length, 3);
    expect(registro.total(MetricaLogroJugador.nacionalidades), 2);
  });

  test('un estado viejo no deshace una carrera completada', () {
    final registro = RegistroJugadores([
      personaje('A', edad: 35, temporadas: 16, puntos: 30000, retirado: true),
    ]);
    registro.actualizar(personaje('A', temporadas: 15, puntos: 29000));
    expect(registro.total(MetricaLogroJugador.puntos), 30000);
    expect(registro.leyendas.length, 1);
  });

  test('ida y vuelta de los datos conserva carreras y dinero exactos', () {
    final original = RegistroJugadores([
      personaje('A', retirado: true, puntos: 34567, ganancias: 9000000000),
      personaje('B', puntos: 31),
    ]);
    final cargado = RegistroJugadores.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as List<Object?>);
    expect(cargado.toJson(), original.toJson());
    expect(cargado.total(MetricaLogroJugador.ganancias), 9000000000);
  });

  test('los logros de una carrera no suman personajes distintos', () {
    final a = personaje('A', puntos: 15000);
    final b = personaje('B', puntos: 15000);
    for (final r in [a, b]) {
      final hito = progresoIndividualJugador(r).singleWhere(
        (p) => p.metrica == MetricaLogroJugador.puntos && p.objetivo == 30000,
      );
      expect(hito.conseguido, isFalse);
      expect(hito.fraccion, 0.5);
    }
  });

  test('al completar una familia conserva el último peldaño', () {
    final registro = RegistroJugadores([personaje('A', puntos: 1500000)]);
    final puntos = progresoGlobalJugador(registro)
        .where((p) => p.metrica == MetricaLogroJugador.puntos);
    final finalizado = proximosLogrosJugador(puntos).single;
    expect(finalizado.objetivo, 1000000);
    expect(finalizado.fraccion, 1);
  });
}
