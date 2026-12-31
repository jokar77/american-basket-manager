import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'entrenador_usuario_repository.dart';
import 'entrenadores_repository.dart' show habilidadesDe;
import 'entrenamiento_tecnico.dart';
import 'lesiones_repository.dart';
import 'nueva_temporada_repository.dart';

PlanEntrenamiento _planDeTemporada(
  PlanEntrenamiento plan, String equipo, int temporada,
) {
  if (plan.equipo == equipo && plan.temporada == temporada) return plan;
  return PlanEntrenamiento(
    general: plan.general, equipo: equipo, temporada: temporada,
    individuales: plan.equipo == equipo ? plan.individuales : const {},
  );
}

Future<void> guardarPlanEntrenamiento(AppDatabase db, FocoEntrenamiento general,
    Map<int, FocoEntrenamiento> individuales) => db.transaction(() async {
  final tecnico = await leerEntrenadorUsuario(db);
  if (tecnico == null || tecnico.equipo == null) {
    throw StateError('Solo decide el entrenamiento el entrenador del equipo');
  }
  if (individuales.length > maximoTrabajoIndividual) {
    throw ArgumentError('Demasiados trabajos individuales');
  }
  final equipo = tecnico.equipo!;
  final plantilla = await (db.select(db.jugadores)..where((j) =>
      j.equipo.equals(equipo) & j.retirado.equals(false))).get();
  final ids = plantilla.map((j) => j.id).toSet();
  if (individuales.keys.any((id) => !ids.contains(id))) {
    throw ArgumentError('El jugador no pertenece al equipo');
  }
  final temporada = await leerTemporada(db);
  final plan = _planDeTemporada(tecnico.entrenamiento, equipo, temporada.numero)
      .copiar(general: general, individuales: individuales);
  await guardarEntrenadorUsuario(db, tecnico.copyWith(entrenamiento: plan));
});

/// Se ejecuta dentro de la misma transacción del partido. El avance por un
/// día y por una temporada entera consume exactamente el mismo trabajo.
Future<void> registrarEntrenamientoTrasPartido(
  AppDatabase db, String equipo, DateTime fecha,
) async {
  final tecnico = await leerEntrenadorUsuario(db);
  if (tecnico == null || tecnico.equipo != equipo) return;
  final temporada = await leerTemporada(db);
  final plan = _planDeTemporada(tecnico.entrenamiento, equipo, temporada.numero);
  final plantilla = await (db.select(db.jugadores)..where((j) =>
      j.equipo.equals(equipo) & j.retirado.equals(false))).get();
  final lesionados = await jugadoresFueraDeJuegoEn(db, fecha);
  final unidades = <int, Map<FocoEntrenamiento, int>>{};
  final mejoras = <int, int>{};
  final actualizaciones = <(int, JugadoresCompanion)>[];
  for (final j in plantilla) {
    final progreso = Map<FocoEntrenamiento, int>.of(plan.unidades[j.id] ?? {});
    var cantidad = plan.mejoras[j.id] ?? 0;
    final maximo = j.edad >= 31 ? 1 : maximoMejorasPorTemporada;
    if (!lesionados.contains(j.id) && cantidad < maximo) {
      void sumar(FocoEntrenamiento foco, bool individual) {
        final puntos = unidadesDeEntrenamiento(foco, tecnico.habilidades,
            individual: individual, edad: j.edad);
        if (puntos > 0) progreso[foco] = (progreso[foco] ?? 0) + puntos;
      }
      if (plan.general == FocoEntrenamiento.equilibrado) {
        final foco = _atributoMasBajo(j);
        progreso[foco] = (progreso[foco] ?? 0) + 6;
      } else {
        sumar(plan.general, false);
      }
      final individual = plan.individuales[j.id];
      if (individual != null) sumar(individual, true);
      // Solo un atributo por sesión; no se incrementa media ni potencial,
      // que siguen el proceso anual de desarrollo y envejecimiento.
      final listo = progreso.entries.where((e) => e.value >= unidadesParaMejora).firstOrNull;
      if (listo != null) {
        final cambio = mejoraDeAtributoPorEntrenamiento(j, listo.key);
        if (cambio != null) {
          actualizaciones.add((j.id, cambio));
          cantidad++;
        }
        progreso[listo.key] = listo.value - unidadesParaMejora;
      }
    }
    unidades[j.id] = progreso;
    mejoras[j.id] = cantidad;
  }
  if (actualizaciones.isNotEmpty) {
    await db.batch((b) {
      for (final (id, cambio) in actualizaciones) {
        b.update(db.jugadores, cambio, where: (j) => j.id.equals(id));
      }
    });
  }
  final actualizado = plan.copiar(
    individuales: {for (final j in plantilla)
      if (plan.individuales.containsKey(j.id)) j.id: plan.individuales[j.id]!},
    unidades: unidades, mejoras: mejoras,
  );
  await guardarEntrenadorUsuario(db, tecnico.copyWith(entrenamiento: actualizado));
}

JugadoresCompanion? mejoraDeAtributoPorEntrenamiento(
    Jugador j, FocoEntrenamiento foco) {
  final techo = (j.potencial > j.media ? j.potencial : j.media) + 10;
  bool sube(int v) => v < techo && v < 99;
  final atributo = foco == FocoEntrenamiento.desarrolloJuvenil
      ? _atributoMasBajo(j)
      : foco;
  return switch (atributo) {
    FocoEntrenamiento.ataque when sube(j.atrAtaque) =>
      JugadoresCompanion(atrAtaque: Value(j.atrAtaque + 1)),
    FocoEntrenamiento.defensa when sube(j.atrDefensa) =>
      JugadoresCompanion(atrDefensa: Value(j.atrDefensa + 1)),
    FocoEntrenamiento.tiro when sube(j.atrTiro3) =>
      JugadoresCompanion(atrTiro3: Value(j.atrTiro3 + 1)),
    _ => null,
  };
}

// El equilibrio reparte el trabajo sin especializar a toda la plantilla.
FocoEntrenamiento _atributoMasBajo(Jugador j) =>
    j.atrAtaque <= j.atrDefensa && j.atrAtaque <= j.atrTiro3
        ? FocoEntrenamiento.ataque
        : j.atrDefensa <= j.atrTiro3
            ? FocoEntrenamiento.defensa : FocoEntrenamiento.tiro;

/// La CPU y el presidente reciben el trabajo de su técnico sin tener que
/// tocar un menú. No se repite al retomar el verano: forma parte del cierre.
Future<void> aplicarEntrenamientosAutomaticos(AppDatabase db) async {
  final usuario = await leerEntrenadorUsuario(db);
  final entrenadores = {for (final e in await db.select(db.entrenadores).get())
    e.equipo: e};
  final partidos = {for (final r in await db.select(db.resultadoTemporada).get())
    r.equipo: r.victorias + r.derrotas};
  final jugadores = await (db.select(db.jugadores)..where((j) => j.retirado.equals(false))).get();
  final cambios = <(int, JugadoresCompanion)>[];
  for (final j in jugadores) {
    final entrenador = entrenadores[j.equipo];
    if (entrenador == null || entrenador.id == usuario?.entrenadorId) continue;
    final habilidades = habilidadesDe(entrenador);
    final general = planAutomatico(habilidades);
    final puntos = general == FocoEntrenamiento.equilibrado ? 6 :
      unidadesDeEntrenamiento(general, habilidades, individual: false, edad: j.edad);
    if ((partidos[j.equipo] ?? 0) * puntos < unidadesParaMejora) continue;
    final cambio = mejoraDeAtributoPorEntrenamiento(j, general == FocoEntrenamiento.equilibrado
      ? _atributoMasBajo(j) : general);
    if (cambio != null) cambios.add((j.id, cambio));
  }
  if (cambios.isNotEmpty) {
    await db.batch((b) {
      for (final (id, cambio) in cambios) {
        b.update(db.jugadores, cambio, where: (j) => j.id.equals(id));
      }
    });
  }
}
