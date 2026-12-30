import 'habilidades_entrenador.dart';

enum InicioEntrenador { libre, realista, retos, emergencia }

/// Una oferta inicial se genera a partir de la liga de ESTA ranura.
class OfertaInicialEntrenador {
  final String equipo;
  final double media;
  final int objetivoVictorias;
  final int plazo;

  const OfertaInicialEntrenador({
    required this.equipo,
    required this.media,
    required this.objetivoVictorias,
    this.plazo = 1,
  });
}

/// La media de los cinco mejores ordena las franquicias; no depende del
/// nombre, de una lista fija ni de los resultados de la temporada real.
List<OfertaInicialEntrenador> ofertasIniciales(
  Map<String, double> medias,
  InicioEntrenador inicio,
) {
  final orden = medias.entries.toList()
    ..sort((a, b) {
      final porMedia = a.value.compareTo(b.value);
      return porMedia == 0 ? a.key.compareTo(b.key) : porMedia;
    });
  final elegibles = switch (inicio) {
    InicioEntrenador.libre => orden,
    InicioEntrenador.realista => orden.take(4).toList(),
    InicioEntrenador.retos => orden.take(3).toList(),
    InicioEntrenador.emergencia => <MapEntry<String, double>>[],
  };
  return [
    for (final (indice, equipo) in elegibles.indexed)
      OfertaInicialEntrenador(
        equipo: equipo.key,
        media: equipo.value,
        objetivoVictorias: inicio == InicioEntrenador.retos
            ? 38 + indice * 3
            : (26 + orden.indexOf(equipo) * 0.9).round(),
        plazo: inicio == InicioEntrenador.retos ? 3 - indice % 2 : 1,
      ),
  ];
}

class EstadoEntrenadorUsuario {
  final int entrenadorId;
  final String nombre;
  final InicioEntrenador inicio;
  final String? equipo;
  final HabilidadesEntrenador habilidades;
  final int puntosDisponibles;
  final int objetivoVictorias;
  final int temporadaLimiteObjetivo;
  final int ultimaTemporadaPremiada;

  const EstadoEntrenadorUsuario({
    required this.entrenadorId,
    required this.nombre,
    required this.inicio,
    required this.equipo,
    required this.habilidades,
    this.puntosDisponibles = 0,
    this.objetivoVictorias = 0,
    this.temporadaLimiteObjetivo = 1,
    this.ultimaTemporadaPremiada = 0,
  });

  EstadoEntrenadorUsuario copyWith({
    String? equipo,
    bool sinEquipo = false,
    HabilidadesEntrenador? habilidades,
    int? puntosDisponibles,
    int? objetivoVictorias,
    int? temporadaLimiteObjetivo,
    int? ultimaTemporadaPremiada,
  }) =>
      EstadoEntrenadorUsuario(
        entrenadorId: entrenadorId,
        nombre: nombre,
        inicio: inicio,
        equipo: sinEquipo ? null : equipo ?? this.equipo,
        habilidades: habilidades ?? this.habilidades,
        puntosDisponibles: puntosDisponibles ?? this.puntosDisponibles,
        objetivoVictorias: objetivoVictorias ?? this.objetivoVictorias,
        temporadaLimiteObjetivo:
            temporadaLimiteObjetivo ?? this.temporadaLimiteObjetivo,
        ultimaTemporadaPremiada:
            ultimaTemporadaPremiada ?? this.ultimaTemporadaPremiada,
      );

  Map<String, dynamic> aJson() => {
        'version': 1,
        'entrenadorId': entrenadorId,
        'nombre': nombre,
        'inicio': inicio.name,
        'equipo': equipo,
        'habilidades': habilidades.aJson(),
        'puntosDisponibles': puntosDisponibles,
        'objetivoVictorias': objetivoVictorias,
        'temporadaLimiteObjetivo': temporadaLimiteObjetivo,
        'ultimaTemporadaPremiada': ultimaTemporadaPremiada,
      };

  factory EstadoEntrenadorUsuario.desdeJson(Map<String, dynamic> json) =>
      EstadoEntrenadorUsuario(
        entrenadorId: json['entrenadorId'] as int,
        nombre: json['nombre'] as String,
        inicio: InicioEntrenador.values.byName(json['inicio'] as String),
        equipo: json['equipo'] as String?,
        habilidades: HabilidadesEntrenador.desdeJson(
            Map<String, dynamic>.from(json['habilidades'] as Map)),
        puntosDisponibles: json['puntosDisponibles'] as int? ?? 0,
        objetivoVictorias: json['objetivoVictorias'] as int? ?? 0,
        temporadaLimiteObjetivo: json['temporadaLimiteObjetivo'] as int? ?? 1,
        ultimaTemporadaPremiada: json['ultimaTemporadaPremiada'] as int? ?? 0,
      );
}

/// Traslada las habilidades visibles a las tres facetas ya usadas por el
/// motor. Un novato puede competir; la progresion no regala un supertecnico.
({int ataque, int defensa, int desarrollo}) facetasDelUsuario(
  HabilidadesEntrenador habilidades,
) {
  int valor(Iterable<HabilidadEntrenador> grupo) {
    final niveles = grupo.map(habilidades.nivel);
    return (65 + 6.8 * niveles.reduce((a, b) => a + b) / grupo.length)
        .round()
        .clamp(1, 99);
  }

  return (
    ataque: valor(HabilidadEntrenador.values
        .where((h) => h.grupo == GrupoHabilidad.ataque)),
    defensa: valor(const [
      HabilidadEntrenador.entrenamientoDefensivo,
      HabilidadEntrenador.defensaExterior,
      HabilidadEntrenador.defensaInterior,
    ]),
    desarrollo: valor(const [
      HabilidadEntrenador.desarrolloJuvenil,
      HabilidadEntrenador.tecnicaIndividual,
    ]),
  );
}
