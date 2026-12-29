import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/data/database/app_database.dart';

/// Cuenta lo que llega de verdad a la base.
class _Contador extends QueryInterceptor {
  int lecturas = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) {
    lecturas++;
    return super.runSelect(executor, statement, args);
  }
}

void main() {
  late _Contador contador;
  late AppDatabase db;

  Future<void> poner(String equipo, int victorias) =>
      db.into(db.resultadoTemporada).insertOnConflictUpdate(
          ResultadoTemporadaCompanion.insert(
              equipo: equipo, victorias: Value(victorias)));

  setUp(() async {
    contador = _Contador();
    db = AppDatabase.forTesting(
        NativeDatabase.memory().interceptWith(contador));
    await poner('LAL', 10);
    await poner('BOS', 20);
    contador.lecturas = 0;
  });
  tearDown(() => db.close());

  Future<int?> victorias(String equipo) async =>
      (await (db.select(db.resultadoTemporada)
                ..where((t) => t.equipo.equals(equipo)))
              .getSingleOrNull())
          ?.victorias;

  test('dentro de una transacción no se pregunta dos veces lo mismo', () async {
    await db.transaction(() async {
      expect(await victorias('LAL'), 10);
      expect(await victorias('LAL'), 10);
      expect(await victorias('BOS'), 20);
    });
    expect(contador.lecturas, 2);
  });

  test('fuera de una transacción se pregunta siempre', () async {
    await victorias('LAL');
    await victorias('LAL');
    expect(contador.lecturas, 2);
  });

  test('al escribir se olvida lo leído de esa tabla', () async {
    await db.transaction(() async {
      expect(await victorias('LAL'), 10);
      await poner('LAL', 11);
      expect(await victorias('LAL'), 11);

      await db.batch((b) => b.update(db.resultadoTemporada,
          const ResultadoTemporadaCompanion(victorias: Value(12)),
          where: (t) => t.equipo.equals('LAL')));
      expect(await victorias('LAL'), 12);

      await db.customStatement(
          "UPDATE resultado_temporada SET victorias = 13 WHERE equipo = 'LAL'");
      expect(await victorias('LAL'), 13);

      await db.delete(db.resultadoTemporada).go();
      expect(await victorias('LAL'), isNull);
    });
  });

  test('lo escrito en una transacción de dentro se ve desde fuera', () async {
    await db.transaction(() async {
      expect(await victorias('LAL'), 10);
      await db.transaction(() async {
        await poner('LAL', 11);
        expect(await victorias('LAL'), 11);
      });
      expect(await victorias('LAL'), 11);
    });
  });

  test('si la de dentro se deshace, vuelve lo de antes', () async {
    await db.transaction(() async {
      expect(await victorias('LAL'), 10);
      try {
        await db.transaction(() async {
          await poner('LAL', 99);
          expect(await victorias('LAL'), 99);
          throw StateError('atrás');
        });
      } on StateError {
        // Lo esperado.
      }
      expect(await victorias('LAL'), 10);
    });
  });
}
