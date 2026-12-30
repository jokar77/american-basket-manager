import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/campeones_repository.dart';
import 'package:manager_nba/domain/carrera_repository.dart';
import 'package:manager_nba/domain/liga_de_carrera.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await importarJugadoresSiHaceFalta(db);
  });
  tearDown(() => db.close());

  test('la Copa se gana a veces, más en un equipo bueno, y no añade partidos',
      () async {
    final jugador = (await (db.select(db.jugadores)
              ..where((t) => t.equipo.equals('CLE'))
              ..limit(1))
            .get())
        .single;
    final niveles = await leerNivelesDeEquipos(db);
    final rng = Random(3);
    int titulos(double nivel) {
      var total = 0;
      for (var i = 0; i < 150; i++) {
        final t = jugarTemporadaDeLiga(
          protagonista: jugador,
          niveles: {...niveles, 'CLE': nivel},
          rng: rng,
        );
        expect(t.rondaCopa, inInclusiveRange(0, 4));
        expect(t.regular.partidos, partidosPorTemporadaNba);
        if (t.esCampeonDeCopa) total++;
      }
      return total;
    }

    final bueno = titulos(90);
    final flojo = titulos(78);
    printOnFailure('bueno $bueno, flojo $flojo');
    expect(bueno, greaterThan(flojo));
    expect(bueno, inInclusiveRange(8, 90));
  });

  test('una Copa ganada queda en el palmarés, la línea de tiempo y no toca '
      'los trofeos de Franquicia', () async {
    final rng = Random(5);
    await crearPartidaCarrera(
        db,
        const IdentidadCarrera(
            apellido: 'Testigo', dorsal: 7, posicion: 'PG', nacionalidad: 'ESP'),
        random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    await entrarAlDraft(db, random: rng);
    // Con el equipo muy por encima del resto, cae en pocas temporadas.
    final equipo = (await leerPartidaCarrera(db))!.equipoNba!;
    final ganadas = <int>[];
    for (var i = 0; i < 12; i++) {
      await leerNivelesDeEquipos(db);
      await db.into(db.nivelEquipoCarrera).insertOnConflictUpdate(
          NivelEquipoCarreraCompanion.insert(equipo: equipo, nivel: 97));
      final r = await avanzarTemporadaNba(db, random: rng);
      if (r.rondaCopa == 4) ganadas.add(r.temporada);
      if (r.seRetira) break;
      await elegirEquipoTemporada(db, r.ofertaQuedarse);
    }
    expect(ganadas, isNotEmpty);

    final jugadorId = (await leerPartidaCarrera(db))!.jugadorId!;
    expect((await leerCarreraParaFicha(db, jugadorId))!.copas, ganadas);
    expect(
        (await leerLineaDeTiempo(db)).where((f) => f.campeonDeCopa).length,
        ganadas.length);
    expect(await equiposConTituloDelUsuario('ist'), isEmpty);
  });
}
