import '../data/database/app_database.dart';

/// Lo que te puede pasar al acabar una serie de los playoffs. El anillo no
/// está: tiene su propia celebración.
enum MomentoDePlayoffs {
  /// Ganar el 9-10 del play-in: aún queda otro partido.
  sigueVivo(bueno: true),

  /// Perder el 7-8: aún queda otro partido.
  otraOportunidad(bueno: false),
  clasificado(bueno: true),
  aSemifinales(bueno: true),
  aFinalDeConferencia(bueno: true),
  aLaFinal(bueno: true),
  caeEnPlayIn(bueno: false),
  caeEnPrimeraRonda(bueno: false),
  caeEnSemifinales(bueno: false),
  caeEnFinalDeConferencia(bueno: false),
  pierdeLaFinal(bueno: false);

  const MomentoDePlayoffs({required this.bueno});
  final bool bueno;
}

/// Tu última serie decidida entre [antes] y [despues], o null si no se ha
/// decidido ninguna (o si era la Final y la has ganado).
///
/// Solo la última: simulando los playoffs de un tirón se deciden varias, y
/// lo que quieres saber es dónde has acabado.
({MomentoDePlayoffs momento, Serie serie})? momentoDePlayoffs(
    List<Serie> antes, List<Serie> despues, String equipo) {
  final yaDecididas = {
    for (final s in antes)
      if (s.ganador != null) s.id,
  };
  final nuevas = [
    for (final s in despues)
      if (s.ganador != null &&
          !yaDecididas.contains(s.id) &&
          (s.equipoA == equipo || s.equipoB == equipo))
        s,
  ]..sort((a, b) => _orden(a).compareTo(_orden(b)));
  if (nuevas.isEmpty) return null;

  final serie = nuevas.last;
  final ganada = serie.ganador == equipo;
  final momento = switch (serie.etapa) {
    'playin_7v8' => ganada
        ? MomentoDePlayoffs.clasificado
        : MomentoDePlayoffs.otraOportunidad,
    'playin_9v10' =>
      ganada ? MomentoDePlayoffs.sigueVivo : MomentoDePlayoffs.caeEnPlayIn,
    'playin_final' =>
      ganada ? MomentoDePlayoffs.clasificado : MomentoDePlayoffs.caeEnPlayIn,
    'semis_a' || 'semis_b' => ganada
        ? MomentoDePlayoffs.aFinalDeConferencia
        : MomentoDePlayoffs.caeEnSemifinales,
    'finalConferencia' => ganada
        ? MomentoDePlayoffs.aLaFinal
        : MomentoDePlayoffs.caeEnFinalDeConferencia,
    'finalNBA' => ganada ? null : MomentoDePlayoffs.pierdeLaFinal,
    _ => ganada
        ? MomentoDePlayoffs.aSemifinales
        : MomentoDePlayoffs.caeEnPrimeraRonda,
  };
  return momento == null ? null : (momento: momento, serie: serie);
}

/// Dentro del play-in, el partido final va después de los otros dos.
int _orden(Serie s) => s.ronda * 2 + (s.etapa == 'playin_final' ? 1 : 0);
