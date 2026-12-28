import 'package:drift/drift.dart';

import '../data/database/app_database.dart';

/// Los consejos del tutorial. Cada uno sale una sola vez, la primera que
/// entras en su pantalla. El `name` es lo que se guarda.
enum PasoTutorial {
  elegirEquipo,
  alineacion,
  estilo,
  patrocinadores,
  menu,
  entrenador,
  clasificacion,
  traspasos,
  ofertas,
  agenciaLibre,
  calendario,
  nbaCup,
  allStar,
  resumen,
  premios,
  playoffs,
  legado,
  tarjeta,
  renovaciones,
  draft,

  /// El último: con él se acaba el tutorial.
  pretemporada,
}

/// Los consejos ya vistos, o null si esta partida no lleva tutorial.
Future<Set<PasoTutorial>?> leerTutorial(AppDatabase db) async {
  final fila = await (db.select(db.franquicia)..where((t) => t.id.equals(0)))
      .getSingleOrNull();
  final texto = fila?.tutorial;
  if (texto == null) return null;
  final vistos = texto.split(',').toSet();
  return {
    for (final p in PasoTutorial.values)
      if (vistos.contains(p.name)) p,
  };
}

Future<void> _guardar(AppDatabase db, String? texto) =>
    (db.update(db.franquicia)..where((t) => t.id.equals(0)))
        .write(FranquiciaCompanion(tutorial: Value(texto)));

/// Arranca el tutorial en la partida, con la elección de equipo ya explicada
/// (ese consejo sale antes de que haya partida).
Future<void> empezarTutorial(AppDatabase db) =>
    _guardar(db, PasoTutorial.elegirEquipo.name);

Future<void> terminarTutorial(AppDatabase db) => _guardar(db, null);

/// Marca [paso] como visto. Devuelve true si hay que enseñarlo ahora: hay
/// tutorial y no había salido.
Future<bool> estrenarConsejo(AppDatabase db, PasoTutorial paso) =>
    db.transaction(() async {
      final vistos = await leerTutorial(db);
      if (vistos == null || vistos.contains(paso)) return false;
      await _guardar(
          db,
          paso == PasoTutorial.values.last
              ? null
              : {...vistos, paso}.map((p) => p.name).join(','));
      return true;
    });
