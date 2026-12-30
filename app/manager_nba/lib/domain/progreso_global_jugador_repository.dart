import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'carrera_repository.dart';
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
        puestoDraft: estado.puestoDraft,
        retirado: retirado,
        hallDeLaFama: hall,
      );
    });
