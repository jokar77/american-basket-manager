import '../data/database/app_database.dart';
import 'playoffs_repository.dart';
import 'premios_repository.dart';
import 'resumen_temporada_repository.dart';
import 'tipo_premio.dart';
import 'torneo_repository.dart';

/// Hasta dónde llegaste en los playoffs.
enum ResultadoEnPlayoffs {
  /// Todavía no se han jugado (o no han terminado para ti).
  pendiente,
  fuera,
  playIn,
  primeraRonda,
  semifinales,
  finalConferencia,
  finalista,
  campeon,
}

/// Lo que sale en la tarjeta de fin de temporada, la que se comparte.
class TarjetaDeTemporada {
  final ResumenDeTemporada resumen;
  final ResultadoEnPlayoffs playoffs;
  final bool ganasteLaCopa;

  /// El que más puntos por partido metió. Null si nadie jugó.
  final JugadorDelResumen? maximoAnotador;

  /// Los premios que se llevaron tus jugadores, del más gordo al menos.
  final List<({TipoPremio premio, String jugador})> premios;

  const TarjetaDeTemporada({
    required this.resumen,
    required this.playoffs,
    required this.ganasteLaCopa,
    required this.maximoAnotador,
    required this.premios,
  });
}

/// Los premios que caben en la tarjeta. Los quintetos se quedan fuera: con
/// un buen equipo son media docena de líneas.
const _premiosDeLaTarjeta = [
  TipoPremio.mvp,
  TipoPremio.mejorDefensor,
  TipoPremio.rookieDelAno,
  TipoPremio.masMejorado,
];

Future<TarjetaDeTemporada> leerTarjetaDeTemporada(
  AppDatabase db,
  String equipo,
) async {
  final resumen = await leerResumenDeTemporada(db, equipo);
  final premios = await leerPremios(db);
  final nombres = {for (final j in resumen.jugadores) j.jugadorId: j.nombre};
  final copa = await leerSeriesTorneo(db);
  // Un fichaje de última hora con dos partidos buenos no es tu máximo
  // anotador.
  final minimo = resumen.partidosJugados ~/ 3;
  final anotadores = resumen.jugadores
      .where((j) => j.partidosJugados > 0 && j.partidosJugados >= minimo);

  return TarjetaDeTemporada(
    resumen: resumen,
    playoffs: resultadoEnPlayoffs(await leerSeries(db), equipo),
    ganasteLaCopa: copa.any((s) => s.etapa == 'final' && s.ganador == equipo),
    maximoAnotador: anotadores.firstOrNull,
    premios: [
      for (final tipo in _premiosDeLaTarjeta)
        for (final p in premios[tipo] ?? const <PremiosTemporadaData>[])
          if (nombres[p.jugadorId] != null)
            (premio: tipo, jugador: nombres[p.jugadorId]!),
    ],
  );
}

/// Sale de tu última serie: la ganada es el anillo, y la perdida, donde
/// caíste.
ResultadoEnPlayoffs resultadoEnPlayoffs(List<Serie> series, String equipo) {
  if (series.isEmpty) return ResultadoEnPlayoffs.pendiente;
  final mias =
      series.where((s) => s.equipoA == equipo || s.equipoB == equipo).toList();
  if (mias.isEmpty) return ResultadoEnPlayoffs.fuera;
  if (mias.any((s) => s.etapa == 'finalNBA' && s.ganador == equipo)) {
    return ResultadoEnPlayoffs.campeon;
  }
  if (mias.any((s) => s.ganador == null)) return ResultadoEnPlayoffs.pendiente;

  ResultadoEnPlayoffs de(Serie s) => switch (s.etapa) {
        'finalNBA' => ResultadoEnPlayoffs.finalista,
        'finalConferencia' => ResultadoEnPlayoffs.finalConferencia,
        final e when e.startsWith('semis') => ResultadoEnPlayoffs.semifinales,
        final e when e.startsWith('ronda1') => ResultadoEnPlayoffs.primeraRonda,
        _ => ResultadoEnPlayoffs.playIn,
      };
  return mias.map(de).reduce((a, b) => a.index >= b.index ? a : b);
}
