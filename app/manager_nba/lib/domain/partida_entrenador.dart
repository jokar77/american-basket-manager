import 'habilidades_entrenador.dart';
import 'carrera_laboral_entrenador.dart';
import 'bandeja_entrenador.dart';
import 'peticiones_entrenador.dart';
import 'entrenamiento_tecnico.dart';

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
  final int prestigio;
  final int confianza;
  final int diferenciaObjetivo;
  final int victoriasUltimoAnio;
  final int temporadaOfertas;
  final List<OfertaLaboralEntrenador> ofertasLaborales;
  final int temporadaDecisionLaboral;
  final int bonusObjetivo;
  final int temporadaObjetivoNegociado;
  final int temporadaRevisionLaboral;
  final int partidosUltimaRevision;
  final int partidoAvisoDirectiva;
  final BandejaEntrenador bandeja;
  final List<PeticionTecnica> peticiones;
  final PlanEntrenamiento entrenamiento;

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
    this.prestigio = 20,
    this.confianza = 60,
    this.diferenciaObjetivo = 0,
    this.victoriasUltimoAnio = 0,
    this.temporadaOfertas = 0,
    this.ofertasLaborales = const [],
    this.temporadaDecisionLaboral = 0,
    this.bonusObjetivo = 0,
    this.temporadaObjetivoNegociado = 0,
    this.temporadaRevisionLaboral = 0,
    this.partidosUltimaRevision = 0,
    this.partidoAvisoDirectiva = 0,
    this.bandeja = const BandejaEntrenador(),
    this.peticiones = const [],
    this.entrenamiento = const PlanEntrenamiento(),
  });

  EstadoEntrenadorUsuario copyWith({
    String? equipo,
    bool sinEquipo = false,
    HabilidadesEntrenador? habilidades,
    int? puntosDisponibles,
    int? objetivoVictorias,
    int? temporadaLimiteObjetivo,
    int? ultimaTemporadaPremiada,
    int? prestigio,
    int? confianza,
    int? diferenciaObjetivo,
    int? victoriasUltimoAnio,
    int? temporadaOfertas,
    List<OfertaLaboralEntrenador>? ofertasLaborales,
    int? temporadaDecisionLaboral,
    int? bonusObjetivo,
    int? temporadaObjetivoNegociado,
    int? temporadaRevisionLaboral,
    int? partidosUltimaRevision,
    int? partidoAvisoDirectiva,
    BandejaEntrenador? bandeja,
    List<PeticionTecnica>? peticiones,
    PlanEntrenamiento? entrenamiento,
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
        prestigio: prestigio ?? this.prestigio,
        confianza: confianza ?? this.confianza,
        diferenciaObjetivo: diferenciaObjetivo ?? this.diferenciaObjetivo,
        victoriasUltimoAnio: victoriasUltimoAnio ?? this.victoriasUltimoAnio,
        temporadaOfertas: temporadaOfertas ?? this.temporadaOfertas,
        ofertasLaborales: ofertasLaborales ?? this.ofertasLaborales,
        temporadaDecisionLaboral: temporadaDecisionLaboral ?? this.temporadaDecisionLaboral,
        bonusObjetivo: bonusObjetivo ?? this.bonusObjetivo,
        temporadaObjetivoNegociado: temporadaObjetivoNegociado ?? this.temporadaObjetivoNegociado,
        temporadaRevisionLaboral: temporadaRevisionLaboral ?? this.temporadaRevisionLaboral,
        partidosUltimaRevision: partidosUltimaRevision ?? this.partidosUltimaRevision,
        partidoAvisoDirectiva: partidoAvisoDirectiva ?? this.partidoAvisoDirectiva,
        bandeja: bandeja ?? this.bandeja,
        peticiones: peticiones ?? this.peticiones,
        entrenamiento: entrenamiento ?? this.entrenamiento,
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
        'prestigio': prestigio,
        'confianza': confianza,
        'diferenciaObjetivo': diferenciaObjetivo,
        'victoriasUltimoAnio': victoriasUltimoAnio,
        'temporadaOfertas': temporadaOfertas,
        'ofertasLaborales': ofertasLaborales.map((o) => o.aJson()).toList(),
        'temporadaDecisionLaboral': temporadaDecisionLaboral,
        'bonusObjetivo': bonusObjetivo,
        'temporadaObjetivoNegociado': temporadaObjetivoNegociado,
        'temporadaRevisionLaboral': temporadaRevisionLaboral,
        'partidosUltimaRevision': partidosUltimaRevision,
        'partidoAvisoDirectiva': partidoAvisoDirectiva,
        'bandeja': bandeja.aJson(),
        'peticiones': peticiones.map((p) => p.aJson()).toList(),
        'entrenamiento': entrenamiento.aJson(),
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
        prestigio: json['prestigio'] as int? ?? 20,
        confianza: json['confianza'] as int? ?? 60,
        diferenciaObjetivo: json['diferenciaObjetivo'] as int? ?? 0,
        victoriasUltimoAnio: json['victoriasUltimoAnio'] as int? ?? 0,
        temporadaOfertas: json['temporadaOfertas'] as int? ?? 0,
        ofertasLaborales: [
          for (final o in json['ofertasLaborales'] as List? ?? const [])
            OfertaLaboralEntrenador.desdeJson(Map<String, dynamic>.from(o as Map)),
        ],
        temporadaDecisionLaboral: json['temporadaDecisionLaboral'] as int? ?? 0,
        bonusObjetivo: json['bonusObjetivo'] as int? ?? 0,
        temporadaObjetivoNegociado: json['temporadaObjetivoNegociado'] as int? ?? 0,
        temporadaRevisionLaboral: json['temporadaRevisionLaboral'] as int? ?? 0,
        partidosUltimaRevision: json['partidosUltimaRevision'] as int? ?? 0,
        partidoAvisoDirectiva: json['partidoAvisoDirectiva'] as int? ?? 0,
        bandeja: BandejaEntrenador.desdeJson(Map<String, dynamic>.from(json['bandeja'] as Map? ?? const {})),
        entrenamiento: PlanEntrenamiento.desdeJson(Map<String, dynamic>.from(json['entrenamiento'] as Map? ?? const {})),
        peticiones: [for (final p in json['peticiones'] as List? ?? const [])
          PeticionTecnica.desdeJson(Map<String, dynamic>.from(p as Map))],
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
