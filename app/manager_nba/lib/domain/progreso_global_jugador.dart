/// Progreso de una carrera y de todas las carreras del usuario.
library;

/// Detalles originales de una temporada cerrada para las vitrinas.
class TemporadaMuseoJugador {
  const TemporadaMuseoJugador({
    required this.numero, required this.equipo, required this.puntos,
    required this.asistencias, required this.rebotes, required this.partidos,
    this.anillo = false, this.copa = false, this.mvp = false,
    this.mvpFinales = false,
    this.lesionGrave = false,
  });
  final int numero, puntos, asistencias, rebotes, partidos;
  final String equipo;
  final bool anillo, copa, mvp, mvpFinales, lesionGrave;

  Map<String, Object?> toJson() => {
    'numero': numero, 'equipo': equipo, 'puntos': puntos,
    'asistencias': asistencias, 'rebotes': rebotes, 'partidos': partidos,
    'anillo': anillo, 'copa': copa, 'mvp': mvp, 'mvpFinales': mvpFinales,
    'lesionGrave': lesionGrave,
  };

  factory TemporadaMuseoJugador.fromJson(Map<String, Object?> j) =>
      TemporadaMuseoJugador(
        numero: j['numero'] as int, equipo: j['equipo'] as String,
        puntos: j['puntos'] as int, asistencias: j['asistencias'] as int,
        rebotes: j['rebotes'] as int, partidos: j['partidos'] as int,
        anillo: j['anillo'] as bool, copa: j['copa'] as bool,
        mvp: j['mvp'] as bool, mvpFinales: j['mvpFinales'] as bool,
        lesionGrave: j['lesionGrave'] as bool? ?? false,
      );
}

class MedallaMuseoJugador {
  const MedallaMuseoJugador(this.torneo, this.puesto, this.anio);
  final String torneo, puesto;
  final int anio;
  Map<String, Object?> toJson() =>
      {'torneo': torneo, 'puesto': puesto, 'anio': anio};
  factory MedallaMuseoJugador.fromJson(Map<String, Object?> j) =>
      MedallaMuseoJugador(j['torneo'] as String, j['puesto'] as String, j['anio'] as int);
}


/// Recuerdo internacional: registra también los torneos sin medalla.
/// La prima nula significa que el archivo antiguo no conserva ese ingreso.
class TorneoMuseoJugador {
  const TorneoMuseoJugador(this.torneo, this.puesto, this.anio, {this.prima});
  final String torneo, puesto;
  final int anio;
  final int? prima;
  Map<String, Object?> toJson() =>
      {'torneo': torneo, 'puesto': puesto, 'anio': anio, 'prima': prima};
  factory TorneoMuseoJugador.fromJson(Map<String, Object?> j) =>
      TorneoMuseoJugador(j['torneo'] as String, j['puesto'] as String,
        j['anio'] as int, prima: j['prima'] as int?);
}

/// Son datos de temporadas cerradas, no estimaciones ni potencial oculto.
/// El identificador se asigna al crear la partida y no es el número de ranura.
class ResumenJugadorGlobal {
  const ResumenJugadorGlobal({
    required this.id,
    required this.apellido,
    required this.posicion,
    required this.nacionalidad,
    required this.edad,
    this.temporadas = 0,
    this.partidos = 0,
    this.puntos = 0,
    this.asistencias = 0,
    this.rebotes = 0,
    this.anillos = 0,
    this.mvp = 0,
    this.allStar = 0,
    this.mejorMedia = 0,
    this.ganancias = 0,
    this.gastosPersonales = 0,
    this.puestoDraft,
    this.retirado = false,
    this.hallDeLaFama = false,
    this.dorsal,
    this.vitrinaTemporadas = const [],
    this.vitrinaMedallas = const [],
    this.vitrinaTorneos = const [],
  });

  final String id;
  final String apellido;
  final String posicion;
  final String nacionalidad;
  final int edad;
  final int temporadas;
  final int partidos;
  final int puntos;
  final int asistencias;
  final int rebotes;
  final int anillos;
  final int mvp;
  final int allStar;
  final int mejorMedia;
  /// Salarios y primas cobrados, no el saldo disponible tras gastar.
  final int ganancias;
  final int gastosPersonales;
  int get patrimonioNeto => ganancias > gastosPersonales ? ganancias - gastosPersonales : 0;
  final int? puestoDraft;
  final bool retirado;
  final bool hallDeLaFama;
  final int? dorsal;
  final List<TemporadaMuseoJugador> vitrinaTemporadas;
  final List<MedallaMuseoJugador> vitrinaMedallas;
  final List<TorneoMuseoJugador> vitrinaTorneos;

  // Las fotos antiguas solo guardaban medallas: se exponen sin inventar primas.
  List<TorneoMuseoJugador> get torneosExpuestos => vitrinaTorneos.isNotEmpty
      ? vitrinaTorneos : [for (final m in vitrinaMedallas)
          TorneoMuseoJugador(m.torneo, m.puesto, m.anio)];

  Map<String, Object?> toJson() => {
        'id': id,
        'apellido': apellido,
        'posicion': posicion,
        'nacionalidad': nacionalidad,
        'edad': edad,
        'temporadas': temporadas,
        'partidos': partidos,
        'puntos': puntos,
        'asistencias': asistencias,
        'rebotes': rebotes,
        'anillos': anillos,
        'mvp': mvp,
        'allStar': allStar,
        'mejorMedia': mejorMedia,
        'ganancias': ganancias,
        'gastosPersonales': gastosPersonales,
        'puestoDraft': puestoDraft,
        'retirado': retirado,
        'hallDeLaFama': hallDeLaFama,
        'dorsal': dorsal,
        'vitrinaTemporadas': [for (final t in vitrinaTemporadas) t.toJson()],
        'vitrinaMedallas': [for (final m in vitrinaMedallas) m.toJson()],
        'vitrinaTorneos': [for (final t in vitrinaTorneos) t.toJson()],
      };

  factory ResumenJugadorGlobal.fromJson(Map<String, Object?> datos) =>
      ResumenJugadorGlobal(
        id: datos['id'] as String,
        apellido: datos['apellido'] as String,
        posicion: datos['posicion'] as String,
        nacionalidad: datos['nacionalidad'] as String,
        edad: datos['edad'] as int,
        temporadas: datos['temporadas'] as int,
        partidos: datos['partidos'] as int,
        puntos: datos['puntos'] as int,
        asistencias: datos['asistencias'] as int,
        rebotes: datos['rebotes'] as int,
        anillos: datos['anillos'] as int,
        mvp: datos['mvp'] as int,
        allStar: datos['allStar'] as int,
        mejorMedia: datos['mejorMedia'] as int,
        ganancias: datos['ganancias'] as int,
        gastosPersonales: datos['gastosPersonales'] as int? ?? 0,
        puestoDraft: datos['puestoDraft'] as int?,
        retirado: datos['retirado'] as bool,
        hallDeLaFama: datos['hallDeLaFama'] as bool,
        dorsal: datos['dorsal'] as int?,
        vitrinaTemporadas: [for (final t in (datos['vitrinaTemporadas'] as List? ?? const []))
          TemporadaMuseoJugador.fromJson(Map<String, Object?>.from(t as Map))],
        vitrinaMedallas: [for (final m in (datos['vitrinaMedallas'] as List? ?? const []))
          MedallaMuseoJugador.fromJson(Map<String, Object?>.from(m as Map))],
        vitrinaTorneos: [for (final t in (datos['vitrinaTorneos'] as List? ?? const []))
          TorneoMuseoJugador.fromJson(Map<String, Object?>.from(t as Map))],
      );
}

/// Una foto por personaje, no un contador que se incrementa cada vez que
/// se abre una pantalla. Releer una temporada no puede duplicar sus puntos.
class RegistroJugadores {
  RegistroJugadores([Iterable<ResumenJugadorGlobal> registros = const []])
      : _porId = {for (final r in registros) r.id: r};

  final Map<String, ResumenJugadorGlobal> _porId;

  List<ResumenJugadorGlobal> get carreras =>
      List.unmodifiable(_porId.values);
  List<ResumenJugadorGlobal> get leyendas =>
      List.unmodifiable(_porId.values.where((r) => r.retirado));

  void actualizar(ResumenJugadorGlobal nuevo) {
    if (nuevo.id.isEmpty) throw ArgumentError('Identificador vacío');
    final anterior = _porId[nuevo.id];
    // Un guardado antiguo no debe hacer desaparecer una carrera terminada
    // ni restar una temporada que ya se contabilizó.
    if (anterior != null &&
        (anterior.temporadas > nuevo.temporadas ||
            anterior.edad > nuevo.edad ||
            (anterior.retirado && !nuevo.retirado))) {
      return;
    }
    _porId[nuevo.id] = nuevo;
  }

  int total(MetricaLogroJugador metrica) => switch (metrica) {
        MetricaLogroJugador.carreras => leyendas.length,
        MetricaLogroJugador.nacionalidades =>
          leyendas.map((r) => r.nacionalidad).toSet().length,
        _ => _porId.values.fold<int>(0, (suma, r) => suma + metrica.deCarrera(r)),
      };

  List<Map<String, Object?>> toJson() =>
      [for (final r in _porId.values) r.toJson()];

  factory RegistroJugadores.fromJson(List<Object?> datos) {
    final registro = RegistroJugadores();
    for (final fila in datos) {
      registro.actualizar(ResumenJugadorGlobal.fromJson(
        Map<String, Object?>.from(fila as Map<String, Object?>),
      ));
    }
    return registro;
  }
}

enum MetricaLogroJugador {
  puntos,
  asistencias,
  rebotes,
  anillos,
  mvp,
  allStar,
  ganancias,
  carreras,
  nacionalidades,
  hallDeLaFama,
  mejorMedia,
  temporadas;

  int deCarrera(ResumenJugadorGlobal r) => switch (this) {
        puntos => r.puntos,
        asistencias => r.asistencias,
        rebotes => r.rebotes,
        anillos => r.anillos,
        mvp => r.mvp,
        allStar => r.allStar,
        ganancias => r.ganancias,
        carreras => r.retirado ? 1 : 0,
        nacionalidades => r.retirado ? 1 : 0,
        hallDeLaFama => r.retirado && r.hallDeLaFama ? 1 : 0,
        mejorMedia => r.mejorMedia,
        temporadas => r.temporadas,
      };
}

/// Cada peldaño es un logro distinto y tiene una clave estable. Los textos
/// visibles se añadirán a los siete idiomas cuando se integre la pantalla.
const metasGlobalesJugador = <MetricaLogroJugador, List<int>>{
  MetricaLogroJugador.puntos: [50000, 100000, 250000, 500000, 1000000],
  MetricaLogroJugador.asistencias: [10000, 25000, 50000, 100000, 250000],
  MetricaLogroJugador.rebotes: [10000, 25000, 50000, 100000, 250000],
  MetricaLogroJugador.anillos: [10, 25, 50, 100, 250],
  MetricaLogroJugador.mvp: [5, 10, 25, 50, 100],
  MetricaLogroJugador.allStar: [10, 25, 50, 100, 250],
  MetricaLogroJugador.ganancias: [
    1000000000, 5000000000, 10000000000, 25000000000, 50000000000,
  ],
  MetricaLogroJugador.carreras: [5, 15, 30, 50, 100],
  MetricaLogroJugador.nacionalidades: [5, 10, 15, 20],
  MetricaLogroJugador.hallDeLaFama: [1, 5, 10, 25, 50],
};

const metasIndividualesJugador = <MetricaLogroJugador, List<int>>{
  MetricaLogroJugador.puntos: [10000, 20000, 30000],
  MetricaLogroJugador.asistencias: [5000, 10000],
  MetricaLogroJugador.rebotes: [5000, 10000],
  MetricaLogroJugador.anillos: [1, 3, 5],
  MetricaLogroJugador.mvp: [1, 3, 5],
  MetricaLogroJugador.allStar: [1, 5, 10],
  MetricaLogroJugador.ganancias: [100000000, 500000000, 1000000000],
  MetricaLogroJugador.mejorMedia: [90, 95, 99],
  MetricaLogroJugador.temporadas: [10, 15, 20],
  MetricaLogroJugador.hallDeLaFama: [1],
};

class ProgresoLogroJugador {
  const ProgresoLogroJugador({
    required this.global,
    required this.metrica,
    required this.objetivo,
    required this.llevas,
  });

  final bool global;
  final MetricaLogroJugador metrica;
  final int objetivo;
  final int llevas;

  String get clave =>
      'jugador_${global ? 'global' : 'carrera'}_${metrica.name}_$objetivo';
  bool get conseguido => llevas >= objetivo;
  double get fraccion => (llevas / objetivo).clamp(0.0, 1.0).toDouble();
}

List<ProgresoLogroJugador> progresoGlobalJugador(RegistroJugadores registro) =>
    [
      for (final entrada in metasGlobalesJugador.entries)
        for (final objetivo in entrada.value)
          ProgresoLogroJugador(
            global: true,
            metrica: entrada.key,
            objetivo: objetivo,
            llevas: registro.total(entrada.key),
          ),
    ];

List<ProgresoLogroJugador> progresoIndividualJugador(ResumenJugadorGlobal r) =>
    [
      for (final entrada in metasIndividualesJugador.entries)
        for (final objetivo in entrada.value)
          ProgresoLogroJugador(
            global: false,
            metrica: entrada.key,
            objetivo: objetivo,
            llevas: entrada.key.deCarrera(r),
          ),
    ];

/// Solo el próximo objetivo de cada familia para la vista compacta; los
/// anteriores siguen en el catálogo, y al completar la familia se conserva
/// su último peldaño.
List<ProgresoLogroJugador> proximosLogrosJugador(
    Iterable<ProgresoLogroJugador> progresos) {
  final porFamilia = <(bool, MetricaLogroJugador), ProgresoLogroJugador>{};
  for (final p in progresos) {
    final clave = (p.global, p.metrica);
    final anterior = porFamilia[clave];
    if (anterior == null ||
        (anterior.conseguido &&
            (!p.conseguido || p.objetivo > anterior.objetivo)) ||
        (!anterior.conseguido &&
            !p.conseguido &&
            p.objetivo < anterior.objetivo)) {
      porFamilia[clave] = p;
    }
  }
  return porFamilia.values.toList();
}


/// Hazañas de contexto: no se deducen de un total si hacen falta fechas o
/// equipos. Las carreras antiguas sin detalle conservan sus otros logros.
enum HazanaJugador {
  roboDraft,
  lealtad,
  regreso,
  novatoCampeon,
  dinastia,
  tripleCorona,
  doblete,
  renacer,
  oro,
  longevidad,
  tripleDoble,
  tresCoronas,
}

Set<HazanaJugador> hazanasDeJugador(ResumenJugadorGlobal r) {
  final temporadas = r.vitrinaTemporadas.toList()
    ..sort((a,b) => a.numero.compareTo(b.numero));
  final resultado = <HazanaJugador>{};
  if (r.retirado && r.hallDeLaFama && (r.puestoDraft ?? 0) > 30) {
    resultado.add(HazanaJugador.roboDraft);
  }
  if (r.retirado && r.edad >= 40 && r.temporadas > 0) {
    resultado.add(HazanaJugador.longevidad);
  }
  if (r.retirado && temporadas.length >= 10 &&
      temporadas.length == r.temporadas &&
      temporadas.first.numero == 1 && temporadas.last.numero == r.temporadas &&
      temporadas.map((t) => t.numero).toSet().length == temporadas.length &&
      temporadas.map((t) => t.equipo).toSet().length == 1) {
    resultado.add(HazanaJugador.lealtad);
  }
  if (r.vitrinaMedallas.any((m) => m.puesto == 'oro')) {
    resultado.add(HazanaJugador.oro);
  }
  if (temporadas.isEmpty) return resultado;
  final origen = temporadas.first.equipo;
  var salio = false;
  var lesionPrevia = false;
  var rachaAnillos = 0;
  TemporadaMuseoJugador? anterior;
  final equiposCampeones = <String>{};
  for (final t in temporadas) {
    if (t.equipo != origen) {
      salio = true;
    } else if (salio && temporadas.first.numero == 1) {
      resultado.add(HazanaJugador.regreso);
    }
    if (t.anillo) {
      equiposCampeones.add(t.equipo);
      if (t.numero == 1) resultado.add(HazanaJugador.novatoCampeon);
      rachaAnillos = anterior != null && anterior.anillo &&
          anterior.numero == t.numero - 1 && anterior.equipo == t.equipo
          ? rachaAnillos + 1 : 1;
      if (rachaAnillos >= 3) resultado.add(HazanaJugador.dinastia);
      if (t.mvp && t.mvpFinales) resultado.add(HazanaJugador.tripleCorona);
      if (t.copa) resultado.add(HazanaJugador.doblete);
    } else {
      rachaAnillos = 0;
    }
    if (lesionPrevia && (t.anillo || t.mvp)) {
      resultado.add(HazanaJugador.renacer);
    }
    if (t.lesionGrave) lesionPrevia = true;
    if (t.partidos >= 50 && t.puntos >= t.partidos * 10 &&
        t.asistencias >= t.partidos * 10 && t.rebotes >= t.partidos * 10) {
      resultado.add(HazanaJugador.tripleDoble);
    }
    anterior = t;
  }
  if (equiposCampeones.length >= 3) resultado.add(HazanaJugador.tresCoronas);
  return resultado;
}

const metasHazanasGlobales = [1, 5, 10];

Map<HazanaJugador, int> recuentoHazanasJugador(RegistroJugadores registro) {
  final resultado = {for (final h in HazanaJugador.values) h: 0};
  for (final r in registro.carreras) {
    for (final h in hazanasDeJugador(r)) {
      resultado[h] = resultado[h]! + 1;
    }
  }
  return resultado;
}

/// Identifica el peldaño exacto y el ámbito del desbloqueo. No contiene
/// textos traducidos, de modo que sirven tanto para avisar como para navegar.
class LogroJugadorDesbloqueado {
  LogroJugadorDesbloqueado.deMetrica(ProgresoLogroJugador progreso)
      : global = progreso.global,
        metrica = progreso.metrica,
        objetivo = progreso.objetivo,
        hazana = null;

  const LogroJugadorDesbloqueado.deHazana({
    required this.global,
    required HazanaJugador this.hazana,
    required this.objetivo,
  }) : metrica = null;

  final bool global;
  final MetricaLogroJugador? metrica;
  final HazanaJugador? hazana;
  final int objetivo;

  String get clave => metrica != null
      ? 'jugador_${global ? 'global' : 'carrera'}_${metrica!.name}_$objetivo'
      : global ? 'jugador_hazana_global_${hazana!.name}_$objetivo'
      : 'jugador_hazana_carrera_${hazana!.name}';
}

Map<String, LogroJugadorDesbloqueado> logrosJugadorConseguidos(
    RegistroJugadores registro, String idCarrera) {
  final carrera = registro._porId[idCarrera];
  final hazanas = recuentoHazanasJugador(registro);
  final logros = [
    for (final p in progresoGlobalJugador(registro))
      if (p.conseguido) LogroJugadorDesbloqueado.deMetrica(p),
    if (carrera != null) ...[
      for (final p in progresoIndividualJugador(carrera))
        if (p.conseguido) LogroJugadorDesbloqueado.deMetrica(p),
      for (final h in hazanasDeJugador(carrera))
        LogroJugadorDesbloqueado.deHazana(global: false, hazana: h, objetivo: 1),
    ],
    for (final h in HazanaJugador.values)
      for (final objetivo in metasHazanasGlobales)
        if (hazanas[h]! >= objetivo)
          LogroJugadorDesbloqueado.deHazana(global: true, hazana: h, objetivo: objetivo),
  ];
  return {for (final logro in logros) logro.clave: logro};
}

/// Las claves estables permiten detectar solamente los nuevos desbloqueos.
Set<String> clavesLogrosJugador(RegistroJugadores registro, String idCarrera) =>
    logrosJugadorConseguidos(registro, idCarrera).keys.toSet();
