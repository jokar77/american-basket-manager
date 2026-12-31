import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/patrimonio_jugador_repository.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';

ResumenJugadorGlobal carrera(String id, int ganancias, {bool retirado = true}) =>
    ResumenJugadorGlobal(
      id: id,
      apellido: 'Torres',
      posicion: 'PG',
      nacionalidad: 'ESP',
      edad: 38,
      ganancias: ganancias,
      retirado: retirado,
    );

void main() {
  test('solo se liquida al retiro; las ganancias históricas no se gastan',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await guardarResumenJugadorGlobal(db,
        carrera('a', 2000000000, retirado: false));
    await guardarResumenJugadorGlobal(db, carrera('b', 2000000000));
    var p = await leerPatrimonioJugador(db);
    expect(p.gananciasHistoricas, 4000000000);
    expect(p.disponible, 2000000000);
    expect(await comprarActivoLegadoJugador(db, ActivoLegadoJugador.academia),
        ResultadoCompraLegado.fondosInsuficientes);
    await guardarResumenJugadorGlobal(db, carrera('a', 2000000000));
    await guardarResumenJugadorGlobal(db, carrera('a', 2000000000));
    expect(await comprarActivoLegadoJugador(db, ActivoLegadoJugador.academia),
        ResultadoCompraLegado.comprado);
    p = await leerPatrimonioJugador(db);
    expect(p.gananciasHistoricas, 4000000000);
    expect(p.gananciasLiquidadas, 4000000000);
    expect(p.gastado, 3000000000);
    expect(p.disponible, 1000000000);
    expect(p.posee(ActivoLegadoJugador.academia), isTrue);
    expect(await comprarActivoLegadoJugador(db, ActivoLegadoJugador.academia),
        ResultadoCompraLegado.yaComprado);
  });

  test('las compras simultáneas no pueden exceder el saldo', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await guardarResumenJugadorGlobal(db, carrera('a', 5000000000));
    final resultados = await Future.wait([
      comprarActivoLegadoJugador(db, ActivoLegadoJugador.academia),
      comprarActivoLegadoJugador(db, ActivoLegadoJugador.centro),
    ]);
    expect(resultados.where((r) => r == ResultadoCompraLegado.comprado).length, 1);
    expect((await leerPatrimonioJugador(db)).compras.length, 1);
  });

  test('el museo se abre por salas, sin cobrar dos veces ni saltar niveles', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await guardarResumenJugadorGlobal(db, carrera('a', 10000000000));
    const sala = SalaMuseoJugador.campeones;
    expect(await ampliarSalaMuseoJugador(db, sala, 2),
        ResultadoCompraLegado.yaComprado);
    final resultados = await Future.wait([
      ampliarSalaMuseoJugador(db, sala, 1),
      ampliarSalaMuseoJugador(db, sala, 1),
    ]);
    expect(resultados.where((r) => r == ResultadoCompraLegado.comprado).length, 1);
    expect(await ampliarSalaMuseoJugador(db, sala, 2), ResultadoCompraLegado.comprado);
    expect(await ampliarSalaMuseoJugador(db, sala, 3), ResultadoCompraLegado.comprado);
    final p = await leerPatrimonioJugador(db);
    expect(p.nivelSala(sala), 3);
    expect(p.nivelSala(SalaMuseoJugador.premios), 0);
    expect(p.salasAbiertas, 1);
    expect(p.nivelesMuseo, 3);
    expect(p.gastado, 2250000000);
    expect(p.disponible, 7750000000);
    expect(p.gananciasHistoricas, 10000000000);
    expect(await ampliarSalaMuseoJugador(db, sala, 4), ResultadoCompraLegado.yaComprado);
  });

  test('las ocho salas y sus tres niveles cuestan 18.000 millones', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await guardarResumenJugadorGlobal(db, carrera('a', 18000000000));
    for (final sala in SalaMuseoJugador.values) {
      for (var nivel = 1; nivel <= 3; nivel++) {
        expect(await ampliarSalaMuseoJugador(db, sala, nivel), ResultadoCompraLegado.comprado);
      }
    }
    final p = await leerPatrimonioJugador(db);
    expect(p.disponible, 0);
    expect(p.salasAbiertas, 8);
    expect(p.nivelesMuseo, 24);
  });

  test('museo completo de desarrollo equivale a todas las salas básicas', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await guardarResumenJugadorGlobal(db, carrera('a', 10000000000));
    await db.customStatement("INSERT INTO patrimonio_jugador (clave, coste) VALUES ('museo', 8000000000)");
    final p = await leerPatrimonioJugador(db);
    expect(p.salasAbiertas, 8);
    expect(p.nivelesMuseo, 8);
    expect(await ampliarSalaMuseoJugador(db, SalaMuseoJugador.campeones, 1), ResultadoCompraLegado.yaComprado);
    expect(await ampliarSalaMuseoJugador(db, SalaMuseoJugador.campeones, 2), ResultadoCompraLegado.comprado);
    expect((await leerPatrimonioJugador(db)).disponible, 1500000000);
  });
}
