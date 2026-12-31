import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/equipo_personal_jugador_repository.dart';
import 'package:manager_nba/domain/patrimonio_jugador_repository.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';
import 'package:manager_nba/features/modo_carrera/equipo_personal_jugador_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> preparar(AppDatabase db, {int salario = 12000000}) async {
  await db.into(db.partidaCarrera).insert(PartidaCarreraCompanion.insert(
    id: const Value(0), apellido: 'Torres', dorsal: 7, posicion: 'PG',
    nacionalidad: 'ESP', fase: const Value('nba'), temporadaNba: const Value(1),
  ));
  await db.into(db.historialTemporadaCarrera).insert(HistorialTemporadaCarreraCompanion.insert(
    temporada: const Value(1), victorias: 40, derrotas: 42, puesto: 8,
    rondaPlayoffs: 0, salario: salario,
  ));
}

Future<void> terminarSegundoAno(AppDatabase db) async {
  await db.into(db.historialTemporadaCarrera).insert(HistorialTemporadaCarreraCompanion.insert(
    temporada: const Value(2), victorias: 40, derrotas: 42, puesto: 8,
    rondaPlayoffs: 0, salario: 12000000,
  ));
  await (db.update(db.partidaCarrera)..where((t) => t.id.equals(0)))
      .write(const PartidaCarreraCompanion(temporadaNba: Value(2)));
}

void main() {
  test('solo se reserva un servicio por año, y se puede cancelar antes de usarlo', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await preparar(db);
    final resultados = await Future.wait([
      reservarEspecialistaJugador(db, 2, EspecialistaJugador.fisioterapia),
      reservarEspecialistaJugador(db, 2, EspecialistaJugador.preparacion),
    ]);
    expect(resultados.where((x) => x == ResultadoReservaPersonal.reservado).length, 1);
    var f = await leerFinanzasCarreraJugador(db);
    expect(f.gastado, 0);
    expect(f.disponible, 12000000 - f.costeReserva);
    expect(await cancelarEspecialistaJugador(db, 3), isFalse);
    expect(await cancelarEspecialistaJugador(db, 2), isTrue);
    f = await leerFinanzasCarreraJugador(db);
    expect(f.disponible, 12000000);
    expect(f.reserva, isNull);
  });

  test('el gasto se consume al cerrar el año, sin renovar ni cancelar el servicio usado', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await preparar(db);
    expect(await reservarEspecialistaJugador(db, 1, EspecialistaJugador.fisioterapia),
        ResultadoReservaPersonal.noDisponible);
    expect(await reservarEspecialistaJugador(db, 2, EspecialistaJugador.fisioterapia),
        ResultadoReservaPersonal.reservado);
    expect(await especialistaDeTemporada(db, 2), EspecialistaJugador.fisioterapia);
    expect(await especialistaDeTemporada(db, 3), isNull);
    await terminarSegundoAno(db);
    final f = await leerFinanzasCarreraJugador(db);
    expect(f.ingresos, 24000000);
    expect(f.gastado, 3000000);
    expect(f.disponible, 21000000);
    expect(f.reserva, isNull);
    expect(await cancelarEspecialistaJugador(db, 2), isFalse);
    expect(await gastoPersonalCerradoJugador(db, 2), 3000000);
  });

  test('no puedes comprar con sueldo futuro y retirarte libera una reserva', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await preparar(db, salario: 3000000);
    expect(await reservarEspecialistaJugador(db, 2, EspecialistaJugador.preparacion),
        ResultadoReservaPersonal.sinFondos);
    expect(await reservarEspecialistaJugador(db, 2, EspecialistaJugador.fisioterapia),
        ResultadoReservaPersonal.reservado);
    await (db.update(db.partidaCarrera)..where((t) => t.id.equals(0)))
        .write(const PartidaCarreraCompanion(fase: Value('retirado')));
    final f = await leerFinanzasCarreraJugador(db);
    expect(f.patrimonioNeto, 3000000);
    expect(f.costeReserva, 0);
    expect(f.puedeContratar, isFalse);
  });

  test('el legado recibe el neto, pero los logros conservan los salarios brutos', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    const r = ResumenJugadorGlobal(id: 'a', apellido: 'Torres', posicion: 'PG',
        nacionalidad: 'ESP', edad: 40, retirado: true,
        ganancias: 2000000000, gastosPersonales: 5000000);
    await guardarResumenJugadorGlobal(db, r);
    final p = await leerPatrimonioJugador(db);
    expect(p.gananciasHistoricas, 2000000000);
    expect(p.gananciasLiquidadas, 1995000000);
    expect((await leerRegistroJugadores(db)).carreras.single.gastosPersonales, 5000000);
    expect(ResumenJugadorGlobal.fromJson(r.toJson()..remove('gastosPersonales')).patrimonioNeto, 2000000000);
  });

  test('cada especialista solo afecta a su propio ámbito', () {
    expect(EspecialistaJugador.fisioterapia.factorFragilidad, 0.85);
    expect(EspecialistaJugador.preparacion.efectoMedia, 1);
    expect(EspecialistaJugador.representacion.mejorarOferta(10000000), 10500000);
    expect(EspecialistaJugador.preparacion.mejorarOferta(10000000), 10000000);
    expect(EspecialistaJugador.representacion.efectoMedia, 0);
  });

  test('la migración desde 38 conserva los salarios y crea la tabla nueva', () async {
    final carpeta = await Directory.systemTemp.createTemp('equipo-personal');
    addTearDown(() => carpeta.delete(recursive: true));
    final archivo = File('${carpeta.path}/carrera.sqlite');
    var db = AppDatabase.forTesting(NativeDatabase(archivo));
    await preparar(db);
    await db.customStatement('DROP TABLE equipo_personal_jugador');
    await db.customStatement('PRAGMA user_version = 38');
    await db.close();
    db = AppDatabase.forTesting(NativeDatabase(archivo));
    addTearDown(db.close);
    expect((await leerFinanzasCarreraJugador(db)).ingresos, 12000000);
    expect(await reservarEspecialistaJugador(db, 2, EspecialistaJugador.preparacion),
        ResultadoReservaPersonal.reservado);
  });

  testWidgets('el equipo personal muestra el saldo y la reserva a 390 px', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await preparar(db);
      await reservarEspecialistaJugador(db, 2, EspecialistaJugador.fisioterapia);
      await tester.pumpWidget(MaterialApp(home: EquipoPersonalJugadorScreen(db: db)));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('Saldo de la carrera'), findsOneWidget);
    expect(find.text('Fisioterapia'), findsOneWidget);
    expect(find.text('Cancelar reserva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
