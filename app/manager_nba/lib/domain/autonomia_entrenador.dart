import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'estilo_repository.dart';
import 'entrenadores_repository.dart' show leerEntrenadorDe, mediaDe;
import 'franquicia_repository.dart';
import 'posiciones.dart';

/// El presidente puede sugerir, pero el entrenador no entrega una rotación
/// mucho peor ni permite minutos extremos. Los roles se eligen por atributos.
List<RotacionJugadorCompanion> resolverSugerenciaRotacion(
  List<Jugador> plantilla, List<RotacionJugadorCompanion> sugerida, {
  int tolerancia = 5,
}) {
  final base = generarRotacionAutomatica(plantilla);
  if (base.length != 10) return base;
  final porId = {for (final j in plantilla) j.id: j};
  String clave(RotacionJugadorCompanion f) => '${f.posicion.value}:${f.esTitular.value}';
  final mapa = {for (final f in sugerida) clave(f): f};
  final idsSugeridos = sugerida.map((f) => f.jugadorId.value).toSet();
  bool acepta = sugerida.length == 10 && mapa.length == 10 && idsSugeridos.length == 10;
  double nivel(Jugador j, String puesto) => j.media * factorDePuesto(j, puesto);
  for (final f in base) {
    final s = mapa[clave(f)];
    final j = s == null ? null : porId[s.jugadorId.value];
    final original = porId[f.jugadorId.value]!;
    if (j == null || nivel(j, f.posicion.value) < nivel(original, f.posicion.value) - tolerancia) {
      acepta = false;
    }
  }
  final filas = <RotacionJugadorCompanion>[];
  for (final f in base) {
    final s = mapa[clave(f)];
    final jugador = acepta ? s!.jugadorId.value : f.jugadorId.value;
    final titular = f.esTitular.value;
    final sugerenciaTitular = mapa['${f.posicion.value}:true'];
    // Si rechaza la alineación, todavía puede aceptar un pequeño ajuste de
    // minutos cuando se refiere a los mismos jugadores.
    final aceptaMinutos = acepta || (s != null && s.jugadorId.value == jugador &&
        mapa['${f.posicion.value}:${!titular}']?.jugadorId.value ==
          base.firstWhere((b) => b.posicion.value == f.posicion.value &&
              b.esTitular.value != titular).jugadorId.value);
    final minutosTitular = aceptaMinutos
        ? (sugerenciaTitular?.minutos.value ?? 32).clamp(28, 36) : 32;
    filas.add(RotacionJugadorCompanion.insert(
      posicion: f.posicion.value, esTitular: titular, jugadorId: jugador,
      minutos: titular ? minutosTitular : 48 - minutosTitular,
    ));
  }
  final elegidos = filas.map((f) => porId[f.jugadorId.value]!).toList();
  final ataque = [...elegidos]..sort((a, b) => b.atrAtaque.compareTo(a.atrAtaque));
  final defensa = [...elegidos]..sort((a, b) => b.atrDefensa.compareTo(a.atrDefensa));
  final suplentes = filas.where((f) => !f.esTitular.value).map((f) =>
      porId[f.jugadorId.value]!).toList()..sort((a, b) => b.atrAtaque.compareTo(a.atrAtaque));
  return [for (final f in filas) f.copyWith(
    esEstrellaAtaque: Value(f.jugadorId.value == ataque.first.id),
    esEstrellaDefensa: Value(f.jugadorId.value == defensa.firstWhere(
      (j) => j.id != ataque.first.id).id),
    esSextoHombre: Value(f.jugadorId.value == suplentes.first.id),
  )];
}

Future<bool> proponerRotacionAlEntrenador(
  AppDatabase db, String equipo, List<RotacionJugadorCompanion> sugerida,
) => db.transaction(() async {
  final plantilla = await (db.select(db.jugadores)..where((j) =>
      j.equipo.equals(equipo) & j.retirado.equals(false))).get();
  final tecnico = await leerEntrenadorDe(db, equipo);
  final tolerancia = tecnico == null ? 5 : (8 - mediaDe(tecnico) ~/ 15).clamp(2, 5);
  final efectiva = resolverSugerenciaRotacion(plantilla, sugerida, tolerancia: tolerancia);
  if (efectiva.length != 10) throw StateError('Plantilla incompleta');
  await guardarRotacion(db, efectiva);
  // Tras esta decisión los estilos manuales de partidas antiguas vuelven a
  // ser decisión del banquillo. No se toca nada hasta hacer la sugerencia.
  await guardarEstilo(db, null);
  return efectiva.every((f) => sugerida.any((s) => s.posicion.value == f.posicion.value &&
    s.esTitular.value == f.esTitular.value && s.jugadorId.value == f.jugadorId.value &&
    s.minutos.value == f.minutos.value));
});
