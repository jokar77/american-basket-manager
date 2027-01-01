import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  test('devuelve los peldaños y hazañas exactos sin volver a avisar', () async {
    const resumen = ResumenJugadorGlobal(
      id: 'primera', apellido: 'Torres', posicion: 'PG', nacionalidad: 'ESP',
      edad: 40, retirado: true, puntos: 60000, temporadas: 15,
    );
    final nuevos = await guardarYObtenerLogrosJugador(db, resumen);
    expect(nuevos.map((l) => l.clave), containsAll([
      'jugador_global_puntos_50000',
      'jugador_carrera_puntos_10000',
      'jugador_carrera_puntos_20000',
      'jugador_carrera_puntos_30000',
      'jugador_hazana_carrera_longevidad',
      'jugador_hazana_global_longevidad_1',
    ]));
    final global = nuevos.singleWhere((l) => l.clave == 'jugador_global_puntos_50000');
    expect(global.global, isTrue);
    expect(global.metrica, MetricaLogroJugador.puntos);
    expect(global.objetivo, 50000);
    expect(await guardarYObtenerLogrosJugador(db, resumen), isEmpty);
  });

  test('una ranura sin carrera no cuenta para Modo Jugador', () async {
    expect(await leerResumenJugadorGlobal(db, 'ID'), isNull);
  });

  test('lee solo estadísticas y salarios archivados del personaje', () async {
    const equipo = 'BOS';
    final id = await db.into(db.jugadores).insert(
      JugadoresCompanion.insert(
        nombreFicticio: 'Prueba',
        nombreReal: '',
        posicion: 'PG',
        equipo: equipo,
        edad: 20,
        media: 87,
        potencial: 99,
        atrTiro3: 80,
        atrAtaque: 80,
        atrDefensa: 80,
        ptsPg: 15,
        astPg: 5,
        trbPg: 4,
        factorLongevidad: 1,
        edadRetiro: 37,
        salario: const Value(50000000),
      ),
    );
    await db.into(db.partidaCarrera).insert(
      PartidaCarreraCompanion.insert(
        id: const Value(0),
        apellido: 'Prueba',
        dorsal: 7,
        posicion: 'PG',
        nacionalidad: 'ESP',
        fase: const Value('nba'),
        jugadorId: Value(id),
        temporadaNba: const Value(1),
      ),
    );
    await db.into(db.historialEstadisticasJugador).insert(
      HistorialEstadisticasJugadorCompanion.insert(
        temporada: 1,
        jugadorId: id,
        equipo: equipo,
        media: 85,
        partidosJugados: 80,
        puntosTotales: 1500,
        asistenciasTotales: 500,
        rebotesTotales: 400,
      ),
    );
    await db.into(db.historialTemporadaCarrera).insert(
      HistorialTemporadaCarreraCompanion.insert(
        temporada: const Value(1),
        victorias: 60,
        derrotas: 22,
        puesto: 1,
        rondaPlayoffs: 5,
        salario: 25000000,
      ),
    );
    await db.into(db.historialCampeones).insert(
      HistorialCampeonesCompanion.insert(
        equipo: equipo,
        tipo: 'nba',
        fecha: DateTime(2027),
      ),
    );
    await db.into(db.historialPremios).insert(
      HistorialPremiosCompanion.insert(
        temporada: 1,
        tipo: 'mvp',
        jugadorId: id,
        nombreJugador: 'Prueba',
        equipo: equipo,
      ),
    );
    final resumen = (await leerResumenJugadorGlobal(db, 'ID'))!;
    expect(resumen.id, 'ID');
    expect(resumen.puntos, 1500);
    expect(resumen.asistencias, 500);
    expect(resumen.rebotes, 400);
    expect(resumen.anillos, 1);
    expect(resumen.mvp, 1);
    expect(resumen.ganancias, 25000000);
    expect(resumen.mejorMedia, 87);
    expect(resumen.toJson().containsKey('potencial'), isFalse);
    expect(resumen.retirado, isFalse);
  });
}
