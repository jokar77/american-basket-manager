import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/entrenador_usuario_repository.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:manager_nba/domain/legado_gestion_repository.dart';
import 'package:manager_nba/domain/nueva_temporada_repository.dart';
import 'package:manager_nba/domain/partida_entrenador.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  sim.Boxscore partido(String equipo, {int puntos = 25}) => sim.Boxscore(
    equipoLocal: equipo, equipoVisitante: 'NYK',
    marcadorLocal: 110, marcadorVisitante: 100,
    parcialesLocal: const [28, 27, 27, 28],
    parcialesVisitante: const [25, 25, 25, 25],
    statsLocal: [
      sim.EstadisticasJugador(jugadorId: '10', nombreFicticio: 'Prueba',
        minutos: 35, puntos: puntos, asistencias: 7, rebotes: 8),
      sim.EstadisticasJugador(jugadorId: '11', nombreFicticio: 'Suplente',
        minutos: 0, puntos: 0, asistencias: 0, rebotes: 0),
    ],
    statsVisitante: const [],
  );

  test('el legado no duplica partidos ni atribuye el club ancla al técnico', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.franquicia).insert(FranquiciaCompanion.insert(id: const Value(0), equipo: 'DET'));
    await db.into(db.temporada).insert(TemporadaCompanion.insert(id: const Value(0), anioInicio: 2026));
    final entrenador = EstadoEntrenadorUsuario(entrenadorId: 1,
      nombre: 'Prueba', inicio: InicioEntrenador.emergencia,
      equipo: null, habilidades: HabilidadesEntrenador());
    await guardarEntrenadorUsuario(db, entrenador);
    await registrarPartidoLegado(db, clave: 'regular:1', boxscore: partido('DET'));
    expect((await leerLegadoGestion(db)).victorias, 0);

    await guardarEntrenadorUsuario(db, entrenador.copyWith(equipo: 'DET'));
    await registrarPartidoLegado(db, clave: 'regular:2', boxscore: partido('DET'));
    await registrarPartidoLegado(db, clave: 'regular:2', boxscore: partido('DET'));
    await guardarEntrenadorUsuario(db, entrenador.copyWith(equipo: 'LAL'));
    await registrarPartidoLegado(db, clave: 'regular:3', boxscore: partido('DET'));
    await registrarPartidoLegado(db, clave: 'playoffs:1:0',
      boxscore: partido('LAL', puntos: 40), equipoCampeon: 'LAL', titulo: 'liga');
    final legado = await leerLegadoGestion(db);
    expect(legado.victorias, 2);
    expect(legado.equipos, {'DET', 'LAL'});
    expect(legado.titulos, 1);
    expect(legado.jugadores.length, 1);
    expect(legado.top(CategoriaLegado.partidos).single.partidos, 2);
    expect(legado.top(CategoriaLegado.puntos).single.puntos, 65);
    expect(legado.top(CategoriaLegado.asistencias).single.asistencias, 14);
    expect(legado.top(CategoriaLegado.rebotes).single.rebotes, 16);
  });

  test('la temporada 25 no puede generar una 26', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.franquicia).insert(FranquiciaCompanion.insert(id: const Value(0), equipo: 'DET'));
    await db.into(db.temporada).insert(TemporadaCompanion.insert(
      id: const Value(0), anioInicio: 2050,
      numero: const Value(limiteTemporadasGestion)));
    expect((await leerTemporada(db)).numero, 25);
    await expectLater(cerrarTemporada(db), throwsA(isA<StateError>()
      .having((e) => e.message, "mensaje", contains("límite de temporadas"))));
    expect((await leerTemporada(db)).numero, 25);
  });
}
