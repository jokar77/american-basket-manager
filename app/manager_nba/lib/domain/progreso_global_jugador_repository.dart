import 'dart:convert';
import 'dart:math';

import '../data/database/app_database.dart';
import 'carrera_repository.dart';
import 'equipo_personal_jugador_repository.dart';
import 'modo_carrera_repository.dart';
import 'progreso_global_jugador.dart';

/// Adapta los datos ya existentes del modo Jugador al registro global.
/// No toca la simulación ni revela el techo del personaje. El llamante
/// conserva un identificador de carrera distinto para cada partida nueva.
Future<ResumenJugadorGlobal?> leerResumenJugadorGlobal(
  AppDatabase db,
  String idCarrera,
) =>
    db.transaction(() async {
      final estado = await leerPartidaCarrera(db);
      if (estado == null) return null;
      final id = estado.jugadorId;
      final carrera = id == null ? null : await leerCarreraParaFicha(db, id);
      final extras = await leerExtrasDeCarrera(db);
      final temporadas = id == null ? <TemporadaDeCarrera>[] :
          await (db.select(db.historialEstadisticasJugador)
              ..where((t) => t.jugadorId.equals(id))).get();
      final lesionesGraves = {
        for (final t in await db.select(db.historialTemporadaCarrera).get())
          if (t.lesion == GravedadLesion.grave.name) t.temporada,
      };
      final retirado = estado.fase == FaseCarrera.retirado;
      final hall = retirado && id != null &&
          (await (db.select(db.hallDeLaFama)
                    ..where((t) => t.jugadorId.equals(id)))
                  .get())
              .isNotEmpty;
      return ResumenJugadorGlobal(
        id: idCarrera,
        apellido: estado.apellido,
        posicion: estado.posicion,
        nacionalidad: estado.nacionalidad,
        edad: estado.edad,
        temporadas: estado.temporadaNba,
        partidos: carrera?.partidos ?? 0,
        puntos: carrera?.puntos ?? 0,
        asistencias: carrera?.asistencias ?? 0,
        rebotes: carrera?.rebotes ?? 0,
        anillos: carrera?.anillos.length ?? 0,
        mvp: carrera?.vecesGano(TipoPremio.mvp) ?? 0,
        allStar: carrera?.vecesGano(TipoPremio.allStar) ?? 0,
        mejorMedia: (carrera?.mejorMedia ?? 0) > estado.media
            ? carrera!.mejorMedia
            : estado.media,
        ganancias: extras.gananciasTotales,
        gastosPersonales: await gastoPersonalCerradoJugador(db, estado.temporadaNba),
        puestoDraft: estado.puestoDraft,
        retirado: retirado,
        hallDeLaFama: hall,
        dorsal: estado.dorsal,
        vitrinaTemporadas: [
          for (final t in temporadas)
            TemporadaMuseoJugador(
              numero: t.temporada, equipo: t.equipo,
              puntos: t.puntosTotales, asistencias: t.asistenciasTotales,
              rebotes: t.rebotesTotales, partidos: t.partidosJugados,
              anillo: carrera?.anillos.contains(t.temporada) ?? false,
              copa: carrera?.copas.contains(t.temporada) ?? false,
              mvp: carrera?.temporadasDeGano(TipoPremio.mvp).contains(t.temporada) ?? false,
              mvpFinales: carrera?.temporadasDeGano(TipoPremio.mvpFinales).contains(t.temporada) ?? false,
              lesionGrave: lesionesGraves.contains(t.temporada),
            ),
        ],
        vitrinaMedallas: [for (final m in extras.medallero)
          MedallaMuseoJugador(m.torneo.name, m.puesto.name, m.anio)],
        vitrinaTorneos: [for (final t in extras.torneos)
          TorneoMuseoJugador(t.torneo.name, t.puesto.name, t.anio,
            prima: primaSeleccionJugador(t.torneo, t.puesto))],
      );
    });

/// El identificador se guarda en la misma base que la partida. El
/// generador es independiente del azar deportivo, por lo que no cambia
/// las carreras reproducibles con una semilla.
String _nuevoIdCarrera() {
  final rng = Random.secure();
  return List.generate(16, (_) => rng.nextInt(256))
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

/// Se llama después de crear una carrera nueva en una ranura reutilizada
/// sin borrar su base. En las ranuras vacías normales no hace falta:
/// [sincronizarProgresoJugador] asigna la identidad en su primera lectura.
Future<void> asignarNuevaIdentidadJugador(AppDatabase db) async {
  await db.customStatement(
    'INSERT INTO identidad_jugador_global (id, carrera_id) VALUES (0, ?) '
    'ON CONFLICT(id) DO UPDATE SET carrera_id = excluded.carrera_id',
    [_nuevoIdCarrera()],
  );
}

Future<String> _identidadJugador(AppDatabase db) async {
  final existente = await db.customSelect(
    'SELECT carrera_id FROM identidad_jugador_global WHERE id = 0',
  ).getSingleOrNull();
  if (existente != null) return existente.read<String>('carrera_id');
  // La transacción del llamante bloquea las otras escrituras en la ranura.
  await asignarNuevaIdentidadJugador(db);
  return (await db.customSelect(
    'SELECT carrera_id FROM identidad_jugador_global WHERE id = 0',
  ).getSingle()).read<String>('carrera_id');
}

/// Actualiza la foto de una carrera en la base de ajustes, que sobrevive
/// al borrado de la ranura. Repetir tras un cierre de app o una lectura
/// concurrente no suma dos veces. Una foto antigua no deshace el retiro.
Future<void> guardarResumenJugadorGlobal(
  AppDatabase compartida,
  ResumenJugadorGlobal resumen,
) async {
  if (resumen.id.isEmpty) throw ArgumentError('Identificador vacío');
  await compartida.customStatement(
    'INSERT INTO registro_jugador_global '
    '(carrera_id, temporadas, edad, retirado, resumen) VALUES (?, ?, ?, ?, ?) '
    'ON CONFLICT(carrera_id) DO UPDATE SET '
    'temporadas = excluded.temporadas, edad = excluded.edad, '
    'retirado = excluded.retirado, resumen = excluded.resumen '
    'WHERE excluded.temporadas >= registro_jugador_global.temporadas '
    'AND excluded.edad >= registro_jugador_global.edad '
    'AND excluded.retirado >= registro_jugador_global.retirado',
    [
      resumen.id,
      resumen.temporadas,
      resumen.edad,
      resumen.retirado ? 1 : 0,
      jsonEncode(resumen.toJson()),
    ],
  );
}

Future<RegistroJugadores> leerRegistroJugadores(AppDatabase compartida) async {
  final filas = await compartida.customSelect(
    'SELECT resumen FROM registro_jugador_global ORDER BY carrera_id',
  ).get();
  return RegistroJugadores.fromJson([
    for (final fila in filas) jsonDecode(fila.read<String>('resumen')),
  ]);
}

/// Copia una foto consistente de la ranura a la base compartida. También
/// rescata una carrera previa a esta versión; los datos históricos de una
/// ranura ya borrada no se pueden reconstruir. No se toca el motor.
Future<ResumenJugadorGlobal?> sincronizarProgresoJugador(
  AppDatabase partida,
  AppDatabase compartida,
) async {
  final resumen = await _fotoJugador(partida);
  if (resumen != null) {
    await guardarResumenJugadorGlobal(compartida, resumen);
  }
  return resumen;
}


Future<ResumenJugadorGlobal?> _fotoJugador(AppDatabase partida) =>
    partida.transaction(() async {
      if (await leerPartidaCarrera(partida) == null) return null;
      return leerResumenJugadorGlobal(partida, await _identidadJugador(partida));
    });

/// La comparación y el guardado se hacen en una misma transacción del
/// registro compartido; un segundo cierre o relectura no repite el aviso.
Future<List<LogroJugadorDesbloqueado>> guardarYObtenerLogrosJugador(
  AppDatabase compartida,
  ResumenJugadorGlobal resumen,
) => compartida.transaction(() async {
      final antes = clavesLogrosJugador(await leerRegistroJugadores(compartida), resumen.id);
      await guardarResumenJugadorGlobal(compartida, resumen);
      final despues = logrosJugadorConseguidos(await leerRegistroJugadores(compartida), resumen.id);
      return [
        for (final logro in despues.values)
          if (!antes.contains(logro.clave)) logro,
      ];
    });

Future<List<LogroJugadorDesbloqueado>> sincronizarYObtenerLogrosJugador(
  AppDatabase partida,
  AppDatabase compartida,
) async {
  final resumen = await _fotoJugador(partida);
  if (resumen == null) return [];
  return guardarYObtenerLogrosJugador(compartida, resumen);
}

Future<int> guardarYContarLogrosJugador(AppDatabase compartida, ResumenJugadorGlobal resumen) async =>
    (await guardarYObtenerLogrosJugador(compartida, resumen)).length;

Future<int> sincronizarYContarLogrosJugador(AppDatabase partida, AppDatabase compartida) async =>
    (await sincronizarYObtenerLogrosJugador(partida, compartida)).length;
