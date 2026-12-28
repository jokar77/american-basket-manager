import 'package:drift/drift.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

import '../data/database/app_database.dart';

/// El estilo de juego que has elegido, o null si se lo dejas al entrenador:
/// entonces en cada partido se juega a lo que mejor le va a la rotación, que
/// es justo lo que hace la CPU.
Future<sim.EstiloDeJuego?> leerEstilo(AppDatabase db) async {
  final fila = await (db.select(db.franquicia)..where((t) => t.id.equals(0)))
      .getSingleOrNull();
  return estiloDesdeTexto(fila?.estilo);
}

/// Guarda el estilo elegido. Con null vuelve a decidir el entrenador.
Future<void> guardarEstilo(AppDatabase db, sim.EstiloDeJuego? estilo) =>
    (db.update(db.franquicia)..where((t) => t.id.equals(0))).write(
        FranquiciaCompanion(
            estilo: Value(estilo == null ? null : estiloATexto(estilo))));

/// "defensiva,triples,interior,lento".
String estiloATexto(sim.EstiloDeJuego e) =>
    '${e.mentalidad.name},${e.ataque.name},${e.defensa.name},${e.ritmo.name}';

/// Lo contrario de [estiloATexto]. Un valor que ya no exista cae en el
/// término medio en vez de dejar la partida sin poder abrirse.
sim.EstiloDeJuego? estiloDesdeTexto(String? texto) {
  if (texto == null || texto.isEmpty) return null;
  final partes = texto.split(',');
  T valor<T extends Enum>(int i, List<T> valores, T porDefecto) => valores
      .firstWhere((v) => i < partes.length && v.name == partes[i],
          orElse: () => porDefecto);
  return sim.EstiloDeJuego(
    mentalidad:
        valor(0, sim.Mentalidad.values, sim.Mentalidad.equilibrada),
    ataque:
        valor(1, sim.EstiloDeAtaque.values, sim.EstiloDeAtaque.equilibrado),
    defensa:
        valor(2, sim.EstiloDeDefensa.values, sim.EstiloDeDefensa.equilibrada),
    ritmo: valor(3, sim.Ritmo.values, sim.Ritmo.normal),
  );
}
