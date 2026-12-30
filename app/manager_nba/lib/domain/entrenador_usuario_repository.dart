import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'habilidades_entrenador.dart';
import 'carrera_laboral_entrenador.dart';
import 'partida_entrenador.dart';

Future<EstadoEntrenadorUsuario?> leerEntrenadorUsuario(AppDatabase db) async {
  final fila = await db.customSelect(
    'SELECT estado FROM entrenador_usuario WHERE id = 0',
  ).getSingleOrNull();
  if (fila == null) return null;
  return EstadoEntrenadorUsuario.desdeJson(
      jsonDecode(fila.read<String>('estado')) as Map<String, dynamic>);
}

Future<void> guardarEntrenadorUsuario(
  AppDatabase db,
  EstadoEntrenadorUsuario estado,
) =>
    db.customStatement(
      'INSERT INTO entrenador_usuario (id, estado) VALUES (0, ?) '
      'ON CONFLICT(id) DO UPDATE SET estado = excluded.estado',
      [jsonEncode(estado.aJson())],
    );

/// Las mejoras y su coste se guardan juntos con la faceta que usa el motor.
Future<EstadoEntrenadorUsuario> mejorarHabilidadUsuario(
  AppDatabase db,
  HabilidadEntrenador habilidad,
) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      if (estado == null) throw StateError('No hay carrera de entrenador');
      final coste = costeDeMejorar(estado.habilidades.nivel(habilidad));
      if (coste > estado.puntosDisponibles) {
        throw StateError('No quedan puntos suficientes');
      }
      final nuevo = estado.copyWith(
        habilidades: estado.habilidades.mejorar(habilidad),
        puntosDisponibles: estado.puntosDisponibles - coste,
      );
      await guardarEntrenadorUsuario(db, nuevo);
      final facetas = facetasDelUsuario(nuevo.habilidades);
      await (db.update(db.entrenadores)
            ..where((t) => t.id.equals(estado.entrenadorId)))
          .write(EntrenadoresCompanion(
        atrAtaque: Value(facetas.ataque),
        atrDefensa: Value(facetas.defensa),
        atrDesarrollo: Value(facetas.desarrollo),
      ));
      return nuevo;
    });

/// Se puede reintentar un cierre de temporada sin cobrar los puntos dos veces.
Future<void> premiarTemporadaEntrenador(
  AppDatabase db, {
  required int temporada,
  required int victorias,
  bool titulo = false,
}) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      if (estado == null || estado.equipo == null ||
          estado.ultimaTemporadaPremiada >= temporada) {
        return;
      }
      final puntos = puntosPorTemporada(
        objetivoCumplido: victorias >= estado.objetivoVictorias,
        objetivoSuperado: victorias >= estado.objetivoVictorias + 8,
      );
      final evaluacion = evaluarTemporadaTecnico(
        prestigio: estado.prestigio,
        confianza: estado.confianza,
        objetivo: estado.objetivoVictorias,
        victorias: victorias,
        plazoCumplido: temporada >= estado.temporadaLimiteObjetivo,
        titulo: titulo,
      );
      await guardarEntrenadorUsuario(
        db,
        estado.copyWith(
          prestigio: evaluacion.prestigio,
          confianza: evaluacion.confianza,
          diferenciaObjetivo: evaluacion.diferencia,
          victoriasUltimoAnio: victorias,
          bonusObjetivo: 0,
          puntosDisponibles: estado.puntosDisponibles + puntos,
          ultimaTemporadaPremiada: temporada,
        ),
      );
    });
