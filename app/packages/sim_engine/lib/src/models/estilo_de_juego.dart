import '../reglas/pesos_atributos.dart';
import 'jugador_en_partido.dart';

/// Hacia dónde se inclina el equipo: ganar en ataque lo que se pierde en
/// defensa, o al revés.
enum Mentalidad { defensiva, equilibrada, ofensiva }

/// Por dónde se busca la canasta.
enum EstiloDeAtaque { equilibrado, triples, interior, estrella }

/// En qué se apoya la defensa.
enum EstiloDeDefensa { equilibrada, perimetro, interior }

/// Cuántas posesiones se juegan.
enum Ritmo { lento, normal, rapido }

/// Cómo juega un equipo. El de por defecto no cambia nada: es el motor tal
/// y como era antes de que existieran los estilos.
class EstiloDeJuego {
  final Mentalidad mentalidad;
  final EstiloDeAtaque ataque;
  final EstiloDeDefensa defensa;
  final Ritmo ritmo;

  const EstiloDeJuego({
    this.mentalidad = Mentalidad.equilibrada,
    this.ataque = EstiloDeAtaque.equilibrado,
    this.defensa = EstiloDeDefensa.equilibrada,
    this.ritmo = Ritmo.normal,
  });

  EstiloDeJuego copyWith({
    Mentalidad? mentalidad,
    EstiloDeAtaque? ataque,
    EstiloDeDefensa? defensa,
    Ritmo? ritmo,
  }) =>
      EstiloDeJuego(
        mentalidad: mentalidad ?? this.mentalidad,
        ataque: ataque ?? this.ataque,
        defensa: defensa ?? this.defensa,
        ritmo: ritmo ?? this.ritmo,
      );

  /// Lo que mejor le va a [jugadores]. Es a lo que juega la CPU.
  factory EstiloDeJuego.recomendadoPara(List<JugadorEnPartido> jugadores) {
    T mejor<T>(
        List<T> opciones, double Function(T, List<JugadorEnPartido>) encaje) {
      // El término medio puntúa 0, así que solo se elige otra cosa si suma.
      return opciones.reduce((a, b) =>
          encaje(b, jugadores) > encaje(a, jugadores) ? b : a);
    }

    return EstiloDeJuego(
      mentalidad: mejor(Mentalidad.values, encajeDeMentalidad),
      ataque: mejor(EstiloDeAtaque.values, encajeDeAtaque),
      defensa: mejor(EstiloDeDefensa.values, encajeDeDefensa),
      ritmo: mejor(Ritmo.values, encajeDeRitmo),
    );
  }

  /// Minutos que se aguantan a este ritmo antes de cansarse.
  int get minutosSinCansancio => switch (ritmo) {
        Ritmo.lento => PesosAtributos.minutosSinCansancioRitmoLento,
        Ritmo.normal => PesosAtributos.minutosSinCansancio,
        Ritmo.rapido => PesosAtributos.minutosSinCansancioRitmoRapido,
      };

  double get factorRitmo => switch (ritmo) {
        Ritmo.lento => 1 - PesosAtributos.cambioDeRitmo,
        Ritmo.normal => 1.0,
        Ritmo.rapido => 1 + PesosAtributos.cambioDeRitmo,
      };

  /// Lo que suma (o resta) al rating ofensivo del equipo. La mentalidad y
  /// el ritmo que encajan ayudan igual en los dos lados de la pista.
  double aporteOfensivo(List<JugadorEnPartido> jugadores) =>
      (encajeDeAtaque(ataque, jugadores) + _encajeGeneral(jugadores)) *
          PesosAtributos.maxAporteEstilo +
      _cambioPorMentalidad;

  /// Lo que suma (o resta) al rating defensivo del equipo.
  double aporteDefensivo(List<JugadorEnPartido> jugadores) =>
      (encajeDeDefensa(defensa, jugadores) + _encajeGeneral(jugadores)) *
          PesosAtributos.maxAporteEstilo -
      _cambioPorMentalidad;

  double _encajeGeneral(List<JugadorEnPartido> jugadores) =>
      (encajeDeMentalidad(mentalidad, jugadores) +
          encajeDeRitmo(ritmo, jugadores)) /
      2;

  double get _cambioPorMentalidad => switch (mentalidad) {
        Mentalidad.defensiva => -PesosAtributos.cambioDeMentalidad,
        Mentalidad.equilibrada => 0,
        Mentalidad.ofensiva => PesosAtributos.cambioDeMentalidad,
      };

  /// Ajuste al ataque ante el planteamiento defensivo rival. Cerrar una zona
  /// deja más espacio en la otra, pero solo cuenta si los jugadores que
  /// defienden esa zona tienen capacidad para hacerlo. Los planteamientos
  /// equilibrados y el ataque centrado en una estrella no tienen un
  /// contrapeso fijo: pueden buscar soluciones en distintas zonas.
  double aporteContra(
    EstiloDeJuego rival,
    List<JugadorEnPartido> defensores,
  ) {
    if (ataque != EstiloDeAtaque.triples &&
        ataque != EstiloDeAtaque.interior) {
      return 0;
    }
    if (rival.defensa == EstiloDeDefensa.equilibrada) return 0;

    final cierraInterior = rival.defensa == EstiloDeDefensa.interior;
    final linea = defensores.where((j) => _esInterior(j) == cierraInterior);
    final nivel = _media(linea,
        (j) => j.jugador.atrDefensa * j.penalizacionFueraDePosicion);
    final calidad = ((nivel - 60) / 30).clamp(0.0, 1.0).toDouble();
    final coincide = (ataque == EstiloDeAtaque.interior) == cierraInterior;
    return (coincide ? -1.0 : 1.0) *
        calidad *
        PesosAtributos.maxContrapesoTactico;
  }

  /// Cuánto más (o menos) tira [jep] con este ataque, para repartir los
  /// puntos: jugar a triples es que anoten los tiradores.
  double pesoAnotador(JugadorEnPartido jep) {
    const m = PesosAtributos.repartoPorEstilo;
    final favorecido = switch (ataque) {
      EstiloDeAtaque.equilibrado => null,
      EstiloDeAtaque.triples =>
        jep.jugador.atrTiro3 >= PesosAtributos.tiro3DeTirador,
      EstiloDeAtaque.interior => _esInterior(jep),
      EstiloDeAtaque.estrella => jep.esEstrellaAtaque,
    };
    return favorecido == true ? m : 1.0;
  }

  @override
  bool operator ==(Object other) =>
      other is EstiloDeJuego &&
      other.mentalidad == mentalidad &&
      other.ataque == ataque &&
      other.defensa == defensa &&
      other.ritmo == ritmo;

  @override
  int get hashCode => Object.hash(mentalidad, ataque, defensa, ritmo);
}

bool _esInterior(JugadorEnPartido jep) =>
    jep.jugador.posicion == 'PF' || jep.jugador.posicion == 'C';

double _media(Iterable<JugadorEnPartido> jugadores,
    double Function(JugadorEnPartido) valor) {
  var suma = 0.0, minutos = 0;
  for (final j in jugadores) {
    suma += valor(j) * j.minutos;
    minutos += j.minutos;
  }
  return minutos == 0 ? 0 : suma / minutos;
}

/// Lo bien que le va a la plantilla un estilo de ataque, de -1 (fatal) a 1
/// (perfecto); 0 es ni fu ni fa.
///
/// Se compara con el PROPIO equipo y no con la liga: si contara el nivel a
/// secas, los estilos solo serían un premio más para los que ya son buenos.
double encajeDeAtaque(
    EstiloDeAtaque estilo, List<JugadorEnPartido> jugadores) {
  final base = _media(jugadores, (j) => j.jugador.atrAtaque.toDouble());
  switch (estilo) {
    case EstiloDeAtaque.equilibrado:
      return 0;
    case EstiloDeAtaque.triples:
      final tiro = _media(jugadores, (j) => j.jugador.atrTiro3.toDouble());
      return _normalizar(tiro - base, PesosAtributos.encajeTriples);
    case EstiloDeAtaque.interior:
      final dentro = _media(jugadores.where(_esInterior),
          (j) => j.jugador.atrAtaque.toDouble());
      return _normalizar(dentro - base, PesosAtributos.encajeAtaqueInterior);
    case EstiloDeAtaque.estrella:
      final estrella = jugadores.where((j) => j.esEstrellaAtaque).firstOrNull;
      if (estrella == null) return -1;
      return _normalizar(estrella.jugador.atrAtaque - base,
          PesosAtributos.encajeEstrella);
  }
}

/// Igual que [encajeDeAtaque], para la defensa.
double encajeDeDefensa(
    EstiloDeDefensa estilo, List<JugadorEnPartido> jugadores) {
  if (estilo == EstiloDeDefensa.equilibrada) return 0;
  final base = _media(jugadores, (j) => j.jugador.atrDefensa.toDouble());
  final interior = estilo == EstiloDeDefensa.interior;
  final linea = _media(jugadores.where((j) => _esInterior(j) == interior),
      (j) => j.jugador.atrDefensa.toDouble());
  return _normalizar(
      linea - base,
      interior
          ? PesosAtributos.encajeDefensaInterior
          : PesosAtributos.encajeDefensaPerimetro);
}

/// Atacar le va a quien ataca mejor de lo que defiende, y al revés. Un
/// equipo del montón, ni una cosa ni la otra.
double encajeDeMentalidad(
    Mentalidad mentalidad, List<JugadorEnPartido> jugadores) {
  if (mentalidad == Mentalidad.equilibrada) return 0;
  final inclinacion = _normalizar(
      _media(jugadores,
          (j) => (j.jugador.atrAtaque - j.jugador.atrDefensa).toDouble()),
      PesosAtributos.encajeMentalidad);
  return _conMargen(
      mentalidad == Mentalidad.ofensiva ? inclinacion : -inclinacion);
}

/// Correr es cosa de equipos jóvenes; a los veteranos les va el partido
/// lento.
double encajeDeRitmo(Ritmo ritmo, List<JugadorEnPartido> jugadores) {
  if (ritmo == Ritmo.normal) return 0;
  final veterania = _normalizar(
      _media(jugadores, (j) => j.jugador.edad.toDouble()),
      PesosAtributos.encajeRitmo);
  return _conMargen(ritmo == Ritmo.lento ? veterania : -veterania);
}

/// Para que irse a un extremo solo compense a quien de verdad tira hacia él.
double _conMargen(double encaje) => (encaje - 0.25).clamp(-1.0, 1.0);

double _normalizar(double valor, (double media, double recorrido) escala) =>
    ((valor - escala.$1) / escala.$2).clamp(-1.0, 1.0);
