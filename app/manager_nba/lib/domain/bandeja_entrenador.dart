import 'dart:math';

enum TipoMensajeTecnico {
  bienvenida, traspasos, agenciaLibre, minutos, pelea, critica, prensa,
  ultimatum, despido, peticionAceptada, peticionRechazada,
}

class MensajeTecnico {
  final String id;
  final TipoMensajeTecnico tipo;
  final String equipo;
  final int temporada;
  final DateTime fecha;
  final List<int> jugadores;
  final List<String> nombres;
  final bool leido;
  final int? respuesta;

  const MensajeTecnico({
    required this.id, required this.tipo, required this.equipo,
    required this.temporada, required this.fecha,
    this.jugadores = const [], this.nombres = const [],
    this.leido = false, this.respuesta,
  });

  bool get requiereRespuesta => const {
    TipoMensajeTecnico.traspasos, TipoMensajeTecnico.agenciaLibre,
    TipoMensajeTecnico.minutos, TipoMensajeTecnico.pelea,
    TipoMensajeTecnico.critica, TipoMensajeTecnico.prensa,
  }.contains(tipo);
  bool get grave => const {
    TipoMensajeTecnico.pelea, TipoMensajeTecnico.ultimatum,
    TipoMensajeTecnico.despido,
  }.contains(tipo);

  MensajeTecnico copiar({bool? leido, int? respuesta}) => MensajeTecnico(
    id: id, tipo: tipo, equipo: equipo, temporada: temporada, fecha: fecha,
    jugadores: jugadores, nombres: nombres, leido: leido ?? this.leido,
    respuesta: respuesta ?? this.respuesta,
  );

  Map<String, dynamic> aJson() => {
    'id': id, 'tipo': tipo.name, 'equipo': equipo, 'temporada': temporada,
    'fecha': fecha.toIso8601String(), 'jugadores': jugadores, 'nombres': nombres,
    'leido': leido, 'respuesta': respuesta,
  };
  factory MensajeTecnico.desdeJson(Map<String, dynamic> j) => MensajeTecnico(
    id: j['id'] as String,
    tipo: TipoMensajeTecnico.values.byName(j['tipo'] as String),
    equipo: j['equipo'] as String, temporada: j['temporada'] as int,
    fecha: DateTime.parse(j['fecha'] as String),
    jugadores: List<int>.from(j['jugadores'] as List? ?? const []),
    nombres: List<String>.from(j['nombres'] as List? ?? const []),
    leido: j['leido'] as bool? ?? false, respuesta: j['respuesta'] as int?,
  );
}

/// Solo dos indicadores de vestuario, ambos visibles. El rendimiento cambia
/// poco: los atributos, la rotacion y el rival siguen siendo lo principal.
class RelacionTecnica {
  final int satisfaccion;
  final int relacion;
  const RelacionTecnica({this.satisfaccion = 65, this.relacion = 60});

  RelacionTecnica ajustar(int satisfaccion, int relacion) => RelacionTecnica(
    satisfaccion: (this.satisfaccion + satisfaccion).clamp(0, 100),
    relacion: (this.relacion + relacion).clamp(0, 100),
  );
  double get factorRendimiento =>
      (1 + (satisfaccion - 65) * 0.0004 + (relacion - 60) * 0.00025)
          .clamp(0.96, 1.025);

  Map<String, dynamic> aJson() => {'s': satisfaccion, 'r': relacion};
  factory RelacionTecnica.desdeJson(Map<String, dynamic> j) =>
      RelacionTecnica(satisfaccion: j['s'] as int, relacion: j['r'] as int);
}

class BandejaEntrenador {
  final List<MensajeTecnico> mensajes;
  final Map<int, RelacionTecnica> relaciones;
  final String? equipoRevision;
  final int temporadaRevision;
  final int partidosRevision;
  final int victoriasRevision;
  final int partidoUltimoEvento;
  final bool pausarMercado;
  final bool pausarGraves;

  const BandejaEntrenador({
    this.mensajes = const [], this.relaciones = const {}, this.equipoRevision,
    this.temporadaRevision = 0, this.partidosRevision = 0,
    this.victoriasRevision = 0, this.partidoUltimoEvento = 0,
    this.pausarMercado = true, this.pausarGraves = true,
  });

  int get sinLeer => mensajes.where((m) => !m.leido).length;
  RelacionTecnica relacionDe(int id) => relaciones[id] ?? const RelacionTecnica();

  /// Si una queja acabó en un conflicto más reciente, se conserva como
  /// historial pero ya no puede modificarse el ánimo respondiendo al aviso
  /// antiguo. Las respuestas al conflicto son las que cuentan desde entonces.
  bool avisoSuperado(MensajeTecnico m) {
    if (m.tipo != TipoMensajeTecnico.minutos &&
        m.tipo != TipoMensajeTecnico.critica) {
      return false;
    }
    return mensajes.any((a) =>
        a.tipo == TipoMensajeTecnico.pelea &&
        a.equipo == m.equipo &&
        a.temporada == m.temporada &&
        a.fecha.isAfter(m.fecha) &&
        a.jugadores.any(m.jugadores.contains));
  }

  BandejaEntrenador copiar({
    List<MensajeTecnico>? mensajes, Map<int, RelacionTecnica>? relaciones,
    String? equipoRevision, int? temporadaRevision, int? partidosRevision,
    int? victoriasRevision, int? partidoUltimoEvento,
    bool? pausarMercado, bool? pausarGraves,
  }) => BandejaEntrenador(
    mensajes: mensajes ?? this.mensajes, relaciones: relaciones ?? this.relaciones,
    equipoRevision: equipoRevision ?? this.equipoRevision,
    temporadaRevision: temporadaRevision ?? this.temporadaRevision,
    partidosRevision: partidosRevision ?? this.partidosRevision,
    victoriasRevision: victoriasRevision ?? this.victoriasRevision,
    partidoUltimoEvento: partidoUltimoEvento ?? this.partidoUltimoEvento,
    pausarMercado: pausarMercado ?? this.pausarMercado,
    pausarGraves: pausarGraves ?? this.pausarGraves,
  );

  BandejaEntrenador recibir(MensajeTecnico m) =>
      mensajes.any((a) => a.id == m.id) ? this : copiar(mensajes: [m, ...mensajes]);

  Map<String, dynamic> aJson() => {
    'mensajes': mensajes.map((m) => m.aJson()).toList(),
    'relaciones': {for (final e in relaciones.entries) '${e.key}': e.value.aJson()},
    'equipoRevision': equipoRevision, 'temporadaRevision': temporadaRevision,
    'partidosRevision': partidosRevision, 'victoriasRevision': victoriasRevision,
    'partidoUltimoEvento': partidoUltimoEvento,
    'pausarMercado': pausarMercado, 'pausarGraves': pausarGraves,
  };

  factory BandejaEntrenador.desdeJson(Map<String, dynamic> j) => BandejaEntrenador(
    mensajes: [for (final m in j['mensajes'] as List? ?? const [])
      MensajeTecnico.desdeJson(Map<String, dynamic>.from(m as Map))],
    relaciones: {for (final e in (j['relaciones'] as Map? ?? const {}).entries)
      int.parse(e.key as String): RelacionTecnica.desdeJson(
        Map<String, dynamic>.from(e.value as Map))},
    equipoRevision: j['equipoRevision'] as String?,
    temporadaRevision: j['temporadaRevision'] as int? ?? 0,
    partidosRevision: j['partidosRevision'] as int? ?? 0,
    victoriasRevision: j['victoriasRevision'] as int? ?? 0,
    partidoUltimoEvento: j['partidoUltimoEvento'] as int? ?? 0,
    pausarMercado: j['pausarMercado'] as bool? ?? true,
    pausarGraves: j['pausarGraves'] as bool? ?? true,
  );
}

RelacionTecnica revisarRelacion({
  required RelacionTecnica previa, required int minutos, required int esperados,
  required bool buenosResultados, required bool estrella, required int liderazgo,
}) {
  final diferencia = minutos - esperados;
  final ajuste = diferencia < -8 ? -7 : diferencia < -3 ? -4 : 3;
  return previa.ajustar(ajuste + (buenosResultados ? 2 : -2),
      diferencia < -8 ? -2 - (estrella ? 1 : 0) : min(3, 1 + liderazgo ~/ 2));
}

/// Selección determinista. No se inventa una pelea sin antecedentes:
/// ambos jugadores deben haber recibido una queja individual esta temporada,
/// seguir muy descontentos y tener una relación deteriorada con el técnico.
/// El repositorio separa las intervenciones al menos doce partidos.
({TipoMensajeTecnico tipo, List<int> jugadores})? elegirIncidenteVestuario({
  required Map<int, RelacionTecnica> relaciones,
  required List<int> disponibles,
  required Set<int> estrellas,
  required List<MensajeTecnico> historial,
  required bool buenosResultados,
}) {
  final candidatos = disponibles.where((id) =>
      (relaciones[id]?.satisfaccion ?? 65) <= 48).toList()
    ..sort((a, b) {
      final prioridad = (estrellas.contains(b) ? 1 : 0) -
          (estrellas.contains(a) ? 1 : 0);
      if (prioridad != 0) return prioridad;
      final gravedad = relaciones[a]!.satisfaccion
          .compareTo(relaciones[b]!.satisfaccion);
      return gravedad != 0 ? gravedad : a.compareTo(b);
    });
  final avisados = {
    for (final m in historial)
      if (m.tipo == TipoMensajeTecnico.minutos ||
          m.tipo == TipoMensajeTecnico.critica)
        ...m.jugadores,
  };
  if (!buenosResultados &&
      !historial.any((m) => m.tipo == TipoMensajeTecnico.pelea)) {
    final graves = candidatos.where((id) =>
        avisados.contains(id) &&
        relaciones[id]!.satisfaccion <= 35 &&
        relaciones[id]!.relacion <= 50).take(2).toList();
    if (graves.length == 2) {
      return (tipo: TipoMensajeTecnico.pelea, jugadores: graves);
    }
  }

  final tratados = {for (final m in historial) ...m.jugadores};
  final nuevo = candidatos.where((id) => !tratados.contains(id)).firstOrNull;
  if (nuevo == null) return null;
  return (
    tipo: estrellas.contains(nuevo) && !buenosResultados
        ? TipoMensajeTecnico.critica
        : TipoMensajeTecnico.minutos,
    jugadores: [nuevo],
  );
}

/// Las dos respuestas tienen costes distintos. Hablar exige cambios
/// posteriores de minutos; mantener el rol no concede una mejora ficticia.
RelacionTecnica responderVestuario(RelacionTecnica previa,
    TipoMensajeTecnico tipo, int opcion, {required bool segundo}) {
  return switch (tipo) {
    TipoMensajeTecnico.minutos => previa.ajustar(opcion == 0 ? 8 : -4, opcion == 0 ? 5 : -3),
    TipoMensajeTecnico.pelea => previa.ajustar(
        opcion == 0 ? 6 : segundo ? -5 : 3, opcion == 0 ? 6 : segundo ? -8 : 3),
    TipoMensajeTecnico.critica => previa.ajustar(opcion == 0 ? 4 : -3, opcion == 0 ? 7 : -6),
    _ => previa,
  };
}
