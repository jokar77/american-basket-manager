/// Las habilidades son las mismas para quien juega y para los técnicos de
/// la CPU. El presupuesto inicial se comprueba por grupo; el anual es libre.
library;

enum GrupoHabilidad { gestion, desarrollo, ataque, tactica }

enum HabilidadEntrenador {
  labia(GrupoHabilidad.gestion),
  liderazgo(GrupoHabilidad.gestion),
  preparacionFisica(GrupoHabilidad.gestion),
  desarrolloJuvenil(GrupoHabilidad.desarrollo),
  tecnicaIndividual(GrupoHabilidad.desarrollo),
  entrenamientoDefensivo(GrupoHabilidad.desarrollo),
  tiroExterior(GrupoHabilidad.ataque),
  juegoInterior(GrupoHabilidad.ataque),
  juegoColectivo(GrupoHabilidad.ataque),
  defensaExterior(GrupoHabilidad.tactica),
  defensaInterior(GrupoHabilidad.tactica),
  controlDelRitmo(GrupoHabilidad.tactica);

  final GrupoHabilidad grupo;
  const HabilidadEntrenador(this.grupo);
}

const nivelMaximoHabilidad = 5;
const puntosPorGrupoIniciales = 3;
const puntosLibresIniciales = 2;
const puntosIniciales =
    puntosPorGrupoIniciales * 4 + puntosLibresIniciales;

int costeDeMejorar(int nivel) {
  if (nivel < 0 || nivel >= nivelMaximoHabilidad) {
    throw RangeError.range(nivel, 0, nivelMaximoHabilidad - 1);
  }
  return nivel < 3 ? 1 : 2;
}

int costeDelNivel(int nivel) {
  RangeError.checkValueInInterval(nivel, 0, nivelMaximoHabilidad);
  return nivel <= 3 ? nivel : 3 + (nivel - 3) * 2;
}

class HabilidadesEntrenador {
  final Map<HabilidadEntrenador, int> _niveles;

  HabilidadesEntrenador([Map<HabilidadEntrenador, int> niveles = const {}])
      : _niveles = Map.unmodifiable({
          for (final habilidad in HabilidadEntrenador.values)
            habilidad: RangeError.checkValueInInterval(
                niveles[habilidad] ?? 0, 0, nivelMaximoHabilidad),
        });

  int nivel(HabilidadEntrenador habilidad) => _niveles[habilidad]!;

  int puntosDelGrupo(GrupoHabilidad grupo) => HabilidadEntrenador.values
      .where((h) => h.grupo == grupo)
      .fold(0, (suma, h) => suma + costeDelNivel(nivel(h)));

  int get puntosInvertidos => GrupoHabilidad.values
      .fold(0, (suma, grupo) => suma + puntosDelGrupo(grupo));

  /// Durante la creación nunca se pueden comprometer los puntos reservados
  /// para los otros grupos.
  int get puntosLibresUtilizados => GrupoHabilidad.values.fold(0, (suma, g) {
        final sobra = puntosDelGrupo(g) - puntosPorGrupoIniciales;
        return suma + (sobra > 0 ? sobra : 0);
      });

  bool get repartoInicialValido =>
      puntosLibresUtilizados <= puntosLibresIniciales;

  bool get creacionCompleta =>
      repartoInicialValido && puntosInvertidos == puntosIniciales;

  HabilidadesEntrenador mejorar(HabilidadEntrenador habilidad) {
    costeDeMejorar(nivel(habilidad));
    return HabilidadesEntrenador({
      ..._niveles,
      habilidad: nivel(habilidad) + 1,
    });
  }

  /// Los nombres de las habilidades son las claves persistentes del futuro
  /// guardado; las ausentes valen cero al ampliar el sistema.
  Map<String, int> aJson() => {
        for (final h in HabilidadEntrenador.values) h.name: nivel(h),
      };

  factory HabilidadesEntrenador.desdeJson(Map<String, dynamic> datos) =>
      HabilidadesEntrenador({
        for (final h in HabilidadEntrenador.values)
          if (datos[h.name] is int) h: datos[h.name] as int,
      });
}

int puntosPorTemporada({
  required bool objetivoCumplido,
  required bool objetivoSuperado,
}) =>
    3 + (objetivoCumplido || objetivoSuperado ? 1 : 0) +
    (objetivoSuperado ? 1 : 0);

/// Perfil de transición para las partidas existentes. Aprovecha los tres
/// atributos ya guardados y una variación estable por ID. No pretende medir
/// cualidades personales de entrenadores reales. Al persistir las habilidades
/// individuales se usará como punto de partida, sin volver a sortearlas.
HabilidadesEntrenador perfilInicialDeEntrenador({
  required int id,
  required int ataque,
  required int defensa,
  required int desarrollo,
}) {
  int nivel(HabilidadEntrenador h, int base) {
    final variacion = (id * 17 + h.index * 37 + id * h.index * 13) % 25 - 12;
    return ((base + variacion - 40) / 12).round().clamp(0, 5);
  }

  final general = ((ataque + defensa + desarrollo) / 3).round();
  return HabilidadesEntrenador({
    for (final h in HabilidadEntrenador.values)
      h: nivel(
        h,
        switch (h) {
          HabilidadEntrenador.labia ||
          HabilidadEntrenador.liderazgo ||
          HabilidadEntrenador.preparacionFisica ||
          HabilidadEntrenador.controlDelRitmo => general,
          HabilidadEntrenador.desarrolloJuvenil => desarrollo,
          HabilidadEntrenador.tecnicaIndividual => (ataque + desarrollo) ~/ 2,
          HabilidadEntrenador.entrenamientoDefensivo =>
            (defensa + desarrollo) ~/ 2,
          HabilidadEntrenador.tiroExterior ||
          HabilidadEntrenador.juegoInterior ||
          HabilidadEntrenador.juegoColectivo => ataque,
          HabilidadEntrenador.defensaExterior ||
          HabilidadEntrenador.defensaInterior => defensa,
        },
      ),
  });
}
