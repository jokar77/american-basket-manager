enum TipoPeticionTecnica { fichar, refuerzoPorPuesto, salida, renovar, imprescindible, draft }
enum EstadoPeticionTecnica { pendiente, aceptada, rechazada }
enum MotivoPeticionTecnica {
  pendiente, realizada, prioridadAceptada, sinPresupuesto, noHayAcuerdo,
  noEsPrioridad, mercadoCerrado, plantillaCompleta, jugadorNoDisponible,
  protegePlantilla,
}

class PeticionTecnica {
  final String id;
  final TipoPeticionTecnica tipo;
  final String equipo;
  final int temporada;
  final DateTime fecha;
  final int? jugadorId;
  final String objetivo;
  final EstadoPeticionTecnica estado;
  final MotivoPeticionTecnica motivo;
  final String detalle;

  const PeticionTecnica({
    required this.id, required this.tipo, required this.equipo,
    required this.temporada, required this.fecha, required this.objetivo,
    this.jugadorId, this.estado = EstadoPeticionTecnica.pendiente,
    this.motivo = MotivoPeticionTecnica.pendiente, this.detalle = '',
  });

  PeticionTecnica resolver(MotivoPeticionTecnica motivo, {String detalle = ''}) =>
      PeticionTecnica(id: id, tipo: tipo, equipo: equipo, temporada: temporada,
        fecha: fecha, objetivo: objetivo, jugadorId: jugadorId,
        estado: motivo == MotivoPeticionTecnica.realizada ||
            motivo == MotivoPeticionTecnica.prioridadAceptada
          ? EstadoPeticionTecnica.aceptada : EstadoPeticionTecnica.rechazada,
        motivo: motivo, detalle: detalle);

  Map<String, dynamic> aJson() => {
    'id': id, 'tipo': tipo.name, 'equipo': equipo, 'temporada': temporada,
    'fecha': fecha.toIso8601String(), 'jugadorId': jugadorId,
    'objetivo': objetivo, 'estado': estado.name, 'motivo': motivo.name,
    'detalle': detalle,
  };

  factory PeticionTecnica.desdeJson(Map<String, dynamic> j) => PeticionTecnica(
    id: j['id'] as String, tipo: TipoPeticionTecnica.values.byName(j['tipo'] as String),
    equipo: j['equipo'] as String, temporada: j['temporada'] as int,
    fecha: DateTime.parse(j['fecha'] as String), jugadorId: j['jugadorId'] as int?,
    objetivo: j['objetivo'] as String,
    estado: EstadoPeticionTecnica.values.byName(j['estado'] as String),
    motivo: MotivoPeticionTecnica.values.byName(j['motivo'] as String),
    detalle: j['detalle'] as String? ?? '',
  );
}

/// La labia y la confianza abren puertas, pero no eliminan la necesidad
/// deportiva ni convierten un coste excesivo en una buena operación.
double probabilidadDeEscucharTecnico({
  required int labia, required int confianza, required int prestigio,
  required double necesidad, required double coste,
}) => (0.25 + 0.045 * labia + 0.003 * confianza + 0.0015 * prestigio +
    0.25 * necesidad.clamp(0, 1) - 0.30 * coste.clamp(0, 1)).clamp(0.05, 0.95);

/// El valor de mercado es la base. Entregar futuro por un jugador veterano
/// tiene un coste adicional cuando el objetivo de la directiva es reconstruir,
/// menos cuando el proyecto ya aspira a muchas victorias. No bloquea
/// fichajes por edad: hace que el precio y el momento importen.
double costeDeTraspasoTecnico({
  required double valorEntregado,
  required double valorRecibido,
  required int edadObjetivo,
  required int primerasRondas,
  required int jovenesConRecorrido,
  required int objetivoVictorias,
}) {
  final base = (valorEntregado /
          (valorRecibido > 1 ? valorRecibido : 1) - 0.75) / 0.8;
  final futuro = (0.20 * primerasRondas + 0.12 * jovenesConRecorrido)
      .clamp(0.0, 0.45);
  final veterano = ((edadObjetivo - 28) / 6).clamp(0.0, 1.0);
  final reconstruccion = ((45 - objetivoVictorias) / 20).clamp(0.0, 1.0);
  return (base + futuro * (0.35 + 0.65 * reconstruccion) *
      (0.4 + 0.6 * veterano)).clamp(0.0, 1.0).toDouble();
}
