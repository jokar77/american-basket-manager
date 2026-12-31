import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'calendario_repository.dart';
import 'entrenador_usuario_repository.dart';
import 'entrenadores_repository.dart';
import 'equipos_info.dart';
import 'equipos_especiales.dart';
import 'franquicia_repository.dart';
import 'habilidades_entrenador.dart';
import 'partida_entrenador.dart';

Future<Map<String, double>> mediasFranquiciasParaEntrenador(
    AppDatabase db) async {
  final porEquipo = <String, List<int>>{};
  for (final j in await db.select(db.jugadores).get()) {
    if (j.retirado || !esFranquicia(j.equipo) ||
        !equiposInfo.containsKey(j.equipo)) {
      continue;
    }
    porEquipo.putIfAbsent(j.equipo, () => []).add(j.media);
  }
  return {
    for (final entrada in porEquipo.entries)
      entrada.key: _mediaCinco(entrada.value),
  };
}

double _mediaCinco(List<int> medias) {
  final cinco = (medias..sort((a, b) => b.compareTo(a))).take(5).toList();
  return cinco.reduce((a, b) => a + b) / cinco.length;
}

/// Inserta una identidad nueva en la misma liga que usa Franquicia.
/// La fila del entrenador se comparte con el motor, contratos y premios;
/// el documento de carrera guarda lo que pertenece a quien esta jugando.
Future<EstadoEntrenadorUsuario> crearCarreraEntrenador(
  AppDatabase db, {
  required String nombre,
  required InicioEntrenador inicio,
  required HabilidadesEntrenador habilidades,
  String? equipo,
}) async {
  final limpio = nombre.trim();
  if (limpio.isEmpty || limpio.length > 40 || !habilidades.creacionCompleta) {
    throw ArgumentError('Identidad o reparto de habilidades no valido');
  }
  final medias = await mediasFranquiciasParaEntrenador(db);
  final disponibles = ofertasIniciales(medias, inicio);
  final emergencia = inicio == InicioEntrenador.emergencia;
  final oferta = disponibles.where((o) => o.equipo == equipo).firstOrNull;
  if (medias.isEmpty || (emergencia ? equipo != null : oferta == null)) {
    throw ArgumentError('Equipo no disponible para este comienzo');
  }

  // Los calendarios son independientes y se generan para todos los clubes.
  // Durante la busqueda de empleo se usa un ancla tecnica, sin atribuir sus
  // partidos a la carrera del usuario. Al firmar, cambia la franquicia activa.
  final ancla = oferta?.equipo ??
      ofertasIniciales(medias, InicioEntrenador.realista).first.equipo;
  final facetas = facetasDelUsuario(habilidades);

  return db.transaction(() async {
    if (await leerEntrenadorUsuario(db) != null ||
        await leerEquipoFranquicia(db) != null) {
      throw StateError('La ranura ya contiene una partida');
    }
    await crearFranquicia(db, ancla);
    if (!emergencia) await despedirEntrenador(db, ancla);
    final id = await db.into(db.entrenadores).insert(
          EntrenadoresCompanion.insert(
            nombreFicticio: limpio,
            nombreReal: '',
            equipo: emergencia ? equipoAgenciaLibre : ancla,
            // Edad interna para las reglas antiguas. No se usa para limitar
            // la carrera del usuario ni se pide al crearla.
            edad: 35,
            atrAtaque: facetas.ataque,
            atrDefensa: facetas.defensa,
            atrDesarrollo: facetas.desarrollo,
            salario: Value(emergencia ? 0 : salarioMinimoEntrenador),
            aniosContrato: Value(emergencia ? 0 : oferta!.plazo),
          ),
        );
    final estado = EstadoEntrenadorUsuario(
      entrenadorId: id,
      nombre: limpio,
      inicio: inicio,
      equipo: oferta?.equipo,
      habilidades: habilidades,
      objetivoVictorias: oferta?.objetivoVictorias ?? 0,
      temporadaLimiteObjetivo: oferta?.plazo ?? 1,
    );
    await guardarEntrenadorUsuario(db, estado);
    await asegurarRotacion(db, ancla);
    return estado;
  });
}

/// Encuentra un club que realmente va mal en la temporada simulada.
/// No se genera una vacante al azar: debe haber disputado al menos 20
/// partidos y estar claramente por debajo de lo que permite su plantilla.
Future<List<String>> vacantesParaEmergencia(AppDatabase db) async {
  final entrenadores = await db.select(db.entrenadores).get();
  final ocupados = {for (final e in entrenadores) e.equipo};
  final resultados = await db.select(db.resultadoTemporada).get();
  final existentes = resultados.where((r) => !ocupados.contains(r.equipo))
      .map((r) => r.equipo).toList();
  if (existentes.isNotEmpty) return existentes.take(2).toList();
  final medias = await mediasFranquiciasParaEntrenador(db);
  final expectativas = {
    for (final o in ofertasIniciales(medias, InicioEntrenador.libre))
      o.equipo: o.objetivoVictorias,
  };
  final candidatos = resultados.where((r) {
    final partidos = r.victorias + r.derrotas;
    if (!ocupados.contains(r.equipo)) return true;
    final esperado = expectativas[r.equipo] ?? 41;
    return partidos >= 20 &&
        (r.victorias / partidos < 0.30 ||
            (partidos >= 82 && r.victorias < 35)) &&
        esperado * partidos / 82 - r.victorias >= 5;
  }).toList()
    ..sort((a, b) => (a.victorias / (a.victorias + a.derrotas + 1))
        .compareTo(b.victorias / (b.victorias + b.derrotas + 1)));
  // Si acaba la fase regular, aun sin una crisis temprana puede haber un
  // cambio de proyecto en un club claramente perdedor, nunca en un campeon.
  if (candidatos.isEmpty && resultados.isNotEmpty &&
      resultados.every((r) => r.victorias + r.derrotas >= 82)) {
    final perdedores = resultados.where((r) => r.victorias < 35).toList()
      ..sort((a, b) => a.victorias.compareTo(b.victorias));
    candidatos.addAll(perdedores.take(2));
  }
  for (final r in candidatos.take(2)) {
    if (ocupados.contains(r.equipo)) await despedirEntrenador(db, r.equipo);
  }
  return candidatos.take(2).map((r) => r.equipo).toList();
}

/// Avanza una semana real de calendario mientras no se tenga un banquillo.
/// Los avisos de mercado del club ancla no pertenecen a quien busca trabajo.
Future<List<String>> avanzarBusquedaEntrenador(AppDatabase db) async {
  final estado = await leerEntrenadorUsuario(db);
  final ancla = await leerEquipoFranquicia(db);
  if (estado == null || estado.equipo != null || ancla == null) {
    throw StateError('No hay una busqueda de empleo activa');
  }
  final vacantes = await vacantesParaEmergencia(db);
  if (vacantes.isNotEmpty) return vacantes;
  final fecha = await fechaActualDeLaLiga(db);
  if (fecha == null) return [];
  final hasta = fecha.add(const Duration(days: 7));
  var tramo = await simularTramo(db, ancla, hasta);
  // Solo hay dos fechas limite; repetir hasta resolver ambas si coinciden.
  for (var i = 0; i < 2 && tramo.eventoBloqueante != null; i++) {
    tramo = await simularTramo(db, ancla, hasta,
        eventoIdAIgnorar: tramo.eventoBloqueante!.id);
  }
  return vacantesParaEmergencia(db);
}

/// Contrata al usuario para una vacante ya abierta, sin reiniciar calendario.
/// Cambia la rotacion y el estilo del club anterior: nunca se arrastran IDs
/// de jugadores que pertenezcan a otro equipo.
Future<EstadoEntrenadorUsuario> aceptarVacanteEntrenador(
  AppDatabase db,
  String equipo,
) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      if (estado == null || estado.equipo != null ||
          !esFranquicia(equipo) || !equiposInfo.containsKey(equipo) ||
          await leerEntrenadorDe(db, equipo) != null) {
        throw StateError('La vacante ya no esta disponible');
      }
      await (db.update(db.entrenadores)
            ..where((t) => t.id.equals(estado.entrenadorId)))
          .write(EntrenadoresCompanion(
        equipo: Value(equipo),
        salario: const Value(salarioMinimoEntrenador),
        aniosContrato: const Value(1),
      ));
      await (db.update(db.franquicia)..where((t) => t.id.equals(0)))
          .write(FranquiciaCompanion(
        equipo: Value(equipo),
        estilo: const Value(null),
      ));
      await db.delete(db.rotacionJugador).go();
      await asegurarRotacion(db, equipo);
      final nuevo = estado.copyWith(equipo: equipo, objetivoVictorias: 30,
        confianza: 60, partidoAvisoDirectiva: 0, partidosUltimaRevision: 0);
      await guardarEntrenadorUsuario(db, nuevo);
      return nuevo;
    });
