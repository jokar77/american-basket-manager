import '../data/database/app_database.dart';
import 'carrera_repository.dart';
import 'lideres_historicos_repository.dart';
import 'modo_carrera_repository.dart';

/// Todo lo que hace falta para el resumen final, leído de una sola vez: la
/// carrera, si entró en el Salón de la Fama y si tiene alguna camiseta
/// retirada.
class DatosDeRetiro {
  final EstadoCarrera estado;
  final CarreraJugador carrera;
  final bool enHallDeLaFama;
  final List<String> camisetasRetiradas;
  final ExtrasDeCarrera extras;
  final PuestosHistoricos puestos;

  const DatosDeRetiro({
    required this.estado,
    required this.carrera,
    required this.enHallDeLaFama,
    required this.camisetasRetiradas,
    required this.extras,
    required this.puestos,
  });

  VeredictoDeCarrera get veredicto =>
      veredictoDe(carrera, enElHall: enHallDeLaFama);

  /// El equipo en el que más partidos jugó, sumando todas sus etapas en él.
  /// Null si no llegó a jugar ninguna temporada.
  String? get equipoDeSuVida {
    final partidos = <String, int>{};
    for (final etapa in carrera.etapas) {
      partidos.update(etapa.equipo, (n) => n + etapa.partidos,
          ifAbsent: () => etapa.partidos);
    }
    return partidos.isEmpty
        ? null
        : partidos.keys.reduce((a, b) => partidos[b]! > partidos[a]! ? b : a);
  }
}

Future<DatosDeRetiro?> leerDatosDeRetiro(
    AppDatabase db, int jugadorId) async {
  final carrera = await leerCarreraParaFicha(db, jugadorId);
  final estado = await leerPartidaCarrera(db);
  if (carrera == null || estado == null) return null;
  final hof = await (db.select(db.hallDeLaFama)
        ..where((t) => t.jugadorId.equals(jugadorId)))
      .getSingleOrNull();
  final camisetas = await (db.select(db.camisetasRetiradas)
        ..where((t) => t.jugadorId.equals(jugadorId)))
      .get();
  return DatosDeRetiro(
    estado: estado,
    carrera: carrera,
    enHallDeLaFama: hof != null,
    camisetasRetiradas: camisetas.map((c) => c.equipo).toList(),
    extras: await leerExtrasDeCarrera(db),
    puestos: await leerPuestosHistoricos(db, jugadorId),
  );
}
