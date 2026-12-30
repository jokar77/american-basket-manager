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
}
