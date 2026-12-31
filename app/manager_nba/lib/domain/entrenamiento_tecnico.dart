import 'habilidades_entrenador.dart';

enum FocoEntrenamiento {
  equilibrado, ataque, defensa, tiro, desarrolloJuvenil, recuperacion,
}

const maximoTrabajoIndividual = 3;
const unidadesParaMejora = 480;
const maximoMejorasPorTemporada = 2;

class PlanEntrenamiento {
  final FocoEntrenamiento general;
  final Map<int, FocoEntrenamiento> individuales;
  final int temporada;
  final String? equipo;
  final Map<int, Map<FocoEntrenamiento, int>> unidades;
  final Map<int, int> mejoras;

  const PlanEntrenamiento({
    this.general = FocoEntrenamiento.equilibrado,
    this.individuales = const {}, this.temporada = 0, this.equipo,
    this.unidades = const {}, this.mejoras = const {},
  });

  PlanEntrenamiento copiar({
    FocoEntrenamiento? general, Map<int, FocoEntrenamiento>? individuales,
    int? temporada, String? equipo,
    Map<int, Map<FocoEntrenamiento, int>>? unidades, Map<int, int>? mejoras,
  }) => PlanEntrenamiento(
    general: general ?? this.general, individuales: individuales ?? this.individuales,
    temporada: temporada ?? this.temporada, equipo: equipo ?? this.equipo,
    unidades: unidades ?? this.unidades, mejoras: mejoras ?? this.mejoras,
  );

  Map<String, dynamic> aJson() => {
    'general': general.name,
    'individuales': {for (final e in individuales.entries) '${e.key}': e.value.name},
    'temporada': temporada, 'equipo': equipo,
    'unidades': {for (final e in unidades.entries) '${e.key}': {
      for (final u in e.value.entries) u.key.name: u.value,
    }},
    'mejoras': {for (final e in mejoras.entries) '${e.key}': e.value},
  };

  factory PlanEntrenamiento.desdeJson(Map<String, dynamic> j) => PlanEntrenamiento(
    general: FocoEntrenamiento.values.byName(j['general'] as String? ?? 'equilibrado'),
    individuales: {for (final e in (j['individuales'] as Map? ?? const {}).entries)
      int.parse(e.key as String): FocoEntrenamiento.values.byName(e.value as String)},
    temporada: j['temporada'] as int? ?? 0, equipo: j['equipo'] as String?,
    unidades: {for (final e in (j['unidades'] as Map? ?? const {}).entries)
      int.parse(e.key as String): {for (final u in (e.value as Map).entries)
        FocoEntrenamiento.values.byName(u.key as String): u.value as int}},
    mejoras: {for (final e in (j['mejoras'] as Map? ?? const {}).entries)
      int.parse(e.key as String): e.value as int},
  );
}

int nivelParaFoco(HabilidadesEntrenador h, FocoEntrenamiento f) => switch (f) {
  FocoEntrenamiento.ataque => h.nivel(HabilidadEntrenador.tecnicaIndividual),
  FocoEntrenamiento.defensa => h.nivel(HabilidadEntrenador.entrenamientoDefensivo),
  FocoEntrenamiento.tiro => h.nivel(HabilidadEntrenador.tiroExterior),
  FocoEntrenamiento.desarrolloJuvenil => h.nivel(HabilidadEntrenador.desarrolloJuvenil),
  FocoEntrenamiento.recuperacion => h.nivel(HabilidadEntrenador.preparacionFisica),
  FocoEntrenamiento.equilibrado => 0,
};

/// La CPU elige el área de trabajo en la que tiene mayor capacidad.
FocoEntrenamiento planAutomatico(HabilidadesEntrenador h) {
  final focos = FocoEntrenamiento.values.where((f) =>
    f != FocoEntrenamiento.equilibrado && f != FocoEntrenamiento.recuperacion).toList()
    ..sort((a, b) => nivelParaFoco(h, b).compareTo(nivelParaFoco(h, a)));
  return nivelParaFoco(h, focos.first) >= 2 ? focos.first : FocoEntrenamiento.equilibrado;
}

int unidadesDeEntrenamiento(FocoEntrenamiento foco, HabilidadesEntrenador h,
    {required bool individual, required int edad}) {
  if (foco == FocoEntrenamiento.equilibrado || foco == FocoEntrenamiento.recuperacion ||
      (foco == FocoEntrenamiento.desarrolloJuvenil && edad > 25)) {
    return 0;
  }
  // Se alcanzan uno o dos puntos de atributo por temporada, no por semana.
  return (individual ? 5 : 6) + nivelParaFoco(h, foco);
}

double factorRecuperacion(HabilidadesEntrenador h, PlanEntrenamiento plan, int id) {
  final general = plan.general == FocoEntrenamiento.recuperacion;
  final individual = plan.individuales[id] == FocoEntrenamiento.recuperacion;
  if (!general && !individual) return 1.0;
  return 1 + (0.004 + 0.002 * h.nivel(HabilidadEntrenador.preparacionFisica)) *
      (individual && general ? 1.3 : 1.0);
}
