import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/entrenadores_importer.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/codigo_de_jugador.dart';
import 'package:manager_nba/domain/lideres_historicos_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  dynamic datos(String fichero) =>
      jsonDecode(File('assets/data/$fichero').readAsStringSync());

  test('el código no cambia nunca: es la clave de todos los datos', () {
    // Los mismos que da tool/jugador.py.
    expect(codigoDe('Pepe Núñez'), 'J-9f722bd1');
    expect(codigoDe('pepe nunez'), codigoDe('Pepe Núñez'));
    expect(codigoDe("P.J. O'Neal-Šarić"), codigoDe('PJ ONeal Saric'));
  });

  test('el juego no lleva dentro el nombre de nadie en activo', () {
    final jugadores = (datos('jugadores.json') as List).cast<Map>();
    final entrenadores = (datos('entrenadores.json') as List).cast<Map>();
    for (final j in [...jugadores, ...entrenadores]) {
      final clave = j['nombre_real'] as String;
      // Los entrenadores inventados no tienen a nadie detrás.
      expect(clave.isEmpty || esCodigo(clave), isTrue,
          reason: '${j['nombre_ficticio']}');
    }
    final claves = {for (final j in jugadores) j['nombre_real']};
    expect(claves, hasLength(jugadores.length), reason: 'códigos repetidos');

    // Y las piezas siguen encajando entre sí.
    expect(claves, containsAll((datos('datos_reales.json') as Map).keys));
    final carreras = (datos('legado_real_scoring.json') as Map).keys;
    final conCodigo = carreras.where((k) => esCodigo('$k')).toList();
    expect(conCodigo, hasLength(582));
    expect(claves, containsAll(conCodigo));
  });

  test('una partida de antes de los códigos se convierte al abrirla', () async {
    final carpeta = Directory.systemTemp.createTempSync('codigos');
    addTearDown(() => carpeta.deleteSync(recursive: true));
    final fichero = File('${carpeta.path}/partida.sqlite');

    var db = AppDatabase.forTesting(NativeDatabase(fichero));
    await importarJugadoresSiHaceFalta(db);
    await importarEntrenadoresSiHaceFalta(db);
    final antes = await (db.select(db.jugadores)..limit(3)).get();
    final entrenador = (await db.select(db.entrenadores).get()).first;
    await db.customStatement(
        "UPDATE jugadores SET nombre_real = 'Pepe Núñez' WHERE id = ?",
        [antes[0].id]);
    await db.customStatement(
        "UPDATE jugadores SET nombre_real = '' WHERE id = ?", [antes[1].id]);
    await db.customStatement(
        "UPDATE entrenadores SET nombre_real = 'Pepe Núñez' WHERE id = ?",
        [entrenador.id]);
    await db.customStatement('PRAGMA user_version = 34');
    await db.close();

    db = AppDatabase.forTesting(NativeDatabase(fichero));
    addTearDown(db.close);
    final despues = await (db.select(db.jugadores)..limit(3)).get();
    expect(despues[0].nombreReal, codigoDe('Pepe Núñez'));
    expect(despues[1].nombreReal, isEmpty, reason: 'los inventados, sin él');
    expect(despues[2], antes[2]);
    expect(
        (await db.select(db.entrenadores).get())
            .firstWhere((x) => x.id == entrenador.id)
            .nombreReal,
        codigoDe('Pepe Núñez'));
  });

  test('en los líderes históricos nunca sale un código', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await importarJugadoresSiHaceFalta(db);
    // Una partida a la que le falta gente del dataset.
    await (db.delete(db.jugadores)..where((t) => t.media.isBiggerThanValue(85)))
        .go();
    final l = await leerLideresHistoricos(db, top: 2000);
    for (final x in [...l.puntos, ...l.asistencias, ...l.rebotes]) {
      expect(esCodigo(x.nombre), isFalse, reason: x.nombreReal);
    }
  });
}
