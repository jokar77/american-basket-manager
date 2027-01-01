/// La liga que rodea al jugador del Modo Carrera: lo bueno que es cada
/// equipo, tus partidos, la clasificación y los playoffs.
///
/// Sigue sin simular las 30 plantillas partido a partido. Cada franquicia
/// se resume en un nivel —sacado de su plantilla real al empezar, y que
/// luego sube y baja con los años—; tus partidos se juegan con el motor de
/// verdad y los de los demás se resuelven con esa misma diferencia de
/// nivel. Es lo mínimo para que elegir equipo importe y se pueda ganar un
/// anillo.
library;

import 'dart:math';

import 'package:sim_engine/sim_engine.dart' as sim;

import '../data/database/app_database.dart';
import 'conferencias.dart';
import 'curva_estadisticas.dart';
import 'jugador_mapping.dart';
import 'posiciones.dart';

/// Partidos por temporada NBA, como en la liga real.
const partidosPorTemporadaNba = 82;

/// Nivel medio de la liga, medido sobre las 30 plantillas del dataset.
const nivelMedioDeLiga = 84.0;

/// Peso de los ocho mejores de la plantilla en el nivel del equipo.
const _pesosPlantilla = [0.17, 0.16, 0.15, 0.14, 0.12, 0.10, 0.08, 0.08];

/// Cuánto se aparta del nivel del equipo cada uno de sus ocho hombres
/// importantes, y los minutos que juega: siempre hay una estrella y un
/// final de banquillo, no ocho clones.
const _escalera = [
  (7, 35), (4, 33), (2, 31), (0, 28), (-2, 23), (-4, 18), (-6, 14), (-7, 12), //
];

/// Qué se puede esperar de un equipo la temporada que viene.
enum SituacionEquipo { aspirante, playoffs, reconstruccion }

double _gauss(Random rng) =>
    sqrt(-2 * log(1 - rng.nextDouble())) * cos(2 * pi * rng.nextDouble());

/// El nivel de las 30 franquicias. La primera vez se calcula de las
/// plantillas reales y se guarda; así una carrera empezada antes de que
/// esto existiera también lo tiene.
Future<Map<String, double>> leerNivelesDeEquipos(AppDatabase db) async {
  final filas = await db.select(db.nivelEquipoCarrera).get();
  if (filas.length == conferenciaPorEquipo.length) {
    return {for (final f in filas) f.equipo: f.nivel};
  }

  final partida = await (db.select(db.partidaCarrera)
        ..where((t) => t.id.equals(0)))
      .getSingleOrNull();
  final plantillas = <String, List<int>>{};
  for (final j in await (db.select(db.jugadores)
        ..where((t) => t.retirado.equals(false)))
      .get()) {
    // Tú no cuentas: lo que aportas se nota ya en la pista.
    if (j.id == partida?.jugadorId) continue;
    plantillas.putIfAbsent(j.equipo, () => []).add(j.media);
  }
  final niveles = <String, double>{};
  for (final equipo in conferenciaPorEquipo.keys) {
    final medias = (plantillas[equipo] ?? const <int>[]).toList()
      ..sort((a, b) => b.compareTo(a));
    niveles[equipo] = medias.length < _pesosPlantilla.length
        ? nivelMedioDeLiga
        : [
            for (var i = 0; i < _pesosPlantilla.length; i++)
              medias[i] * _pesosPlantilla[i],
          ].reduce((a, b) => a + b);
  }
  await _guardarNiveles(db, niveles);
  return niveles;
}

Future<void> _guardarNiveles(AppDatabase db, Map<String, double> niveles) =>
    db.batch((b) => b.insertAllOnConflictUpdate(db.nivelEquipoCarrera, [
          for (final n in niveles.entries)
            NivelEquipoCarreraCompanion.insert(equipo: n.key, nivel: n.value),
        ]));

/// Pasa un verano: nadie es el mejor ni el peor para siempre.
Future<Map<String, double>> moverNivelesDeEquipos(
    AppDatabase db, Map<String, double> niveles, Random rng) async {
  final nuevos = {
    for (final n in niveles.entries)
      n.key: (nivelMedioDeLiga +
              (n.value - nivelMedioDeLiga) * 0.82 +
              _gauss(rng) * 1.3)
          .clamp(78.0, 90.0),
  };
  await _guardarNiveles(db, nuevos);
  return nuevos;
}

/// Los equipos de mejor a peor nivel.
List<String> equiposPorNivel(Map<String, double> niveles) =>
    niveles.keys.toList()..sort((a, b) => niveles[b]!.compareTo(niveles[a]!));

SituacionEquipo situacionDe(String equipo, Map<String, double> niveles) {
  final puesto = equiposPorNivel(niveles).indexOf(equipo);
  if (puesto < 7) return SituacionEquipo.aspirante;
  if (puesto < 18) return SituacionEquipo.playoffs;
  return SituacionEquipo.reconstruccion;
}

/// Tus minutos: dependen de lo bueno que seas y de lo cargado que esté el
/// equipo. Un 70 en un aspirante se come el banquillo.
int minutosDelProtagonista(int media, double nivel) {
  final m = media - (nivel - nivelMedioDeLiga) * 0.6;
  return (12 + (m - 64) * 1.05).round().clamp(10, 37);
}

/// Papel previsto calculado con la misma rotación y criterio de estrella
/// que emplea el motor, sin consumir azar ni cambiar los partidos.
enum RolPrevistoJugador { estrella, titular, rotacion, suplente }

bool esEstrellaAtaqueJugador(int media, double nivel) {
  final mejorCompanero = (nivel + _escalera.first.$1).round().clamp(60, 97);
  return media >= mejorCompanero - 3;
}

({RolPrevistoJugador rol, int minutos}) previsionRolJugador(int media, double nivel) {
  final minutos = minutosDelProtagonista(media, nivel);
  final rol = esEstrellaAtaqueJugador(media, nivel)
      ? RolPrevistoJugador.estrella
      : minutos >= 28 ? RolPrevistoJugador.titular
      : minutos >= 18 ? RolPrevistoJugador.rotacion
      : RolPrevistoJugador.suplente;
  return (rol: rol, minutos: minutos);
}

sim.Jugador _sintetico(String id, String posicion, int media) => sim.Jugador(
      id: id,
      nombreFicticio: '',
      posicion: posicion,
      equipo: 'CPU',
      edad: 27,
      atrAtaque: media,
      atrDefensa: media,
      atrTiro3: media,
      media: media,
      potencial: media,
      // Algo por debajo de su curva: los puntos del equipo se reparten
      // entre todos, y sin esto una estrella de 96 se quedaba en 22.
      ptsPg: puntosTipicos(media) * 0.85,
      astPg: asistenciasTipicas(media, posicion),
      trbPg: rebotesTipicos(media, posicion),
      factorLongevidad: 1.0,
    );

/// Un equipo de nivel [nivel]: contigo, si vas en [protagonista], o sin ti.
sim.EquipoPartido _equipo(String nombre, double nivel,
    {Jugador? protagonista}) {
  final misMinutos = protagonista == null
      ? 0
      : minutosDelProtagonista(protagonista.media, nivel);
  // Sin ti hay un noveno hombre normalito; contigo, ese hueco es tuyo.
  final huecos = [
    ..._escalera,
    if (protagonista == null) (-8, 10),
  ];
  final puestos = [
    for (var i = 0; i < huecos.length; i++)
      posicionesEquipo[i % posicionesEquipo.length],
  ];
  final suma = huecos.fold(0, (a, h) => a + h.$2);
  final disponibles = 240 - misMinutos;
  final minutos = [for (final h in huecos) h.$2 * disponibles ~/ suma];
  var resto = disponibles - minutos.fold(0, (a, b) => a + b);
  for (var i = minutos.length - 1; resto > 0; i--, resto--) {
    minutos[i]++;
  }

  final soyLaEstrella =
      protagonista != null && esEstrellaAtaqueJugador(protagonista.media, nivel);
  return sim.EquipoPartido(nombre: nombre, jugadores: [
    if (protagonista != null)
      sim.JugadorEnPartido(
        jugador: protagonista.toSimJugador(),
        minutos: misMinutos,
        esEstrellaAtaque: soyLaEstrella,
      ),
    for (var i = 0; i < huecos.length; i++)
      sim.JugadorEnPartido(
        jugador: _sintetico('${nombre}_$i', puestos[i],
            (nivel + huecos[i].$1).round().clamp(60, 97)),
        minutos: minutos[i],
        esEstrellaAtaque: i == 0 && !soyLaEstrella,
      ),
  ]);
}

/// Probabilidad de que un equipo de nivel [a] gane un partido a uno de
/// nivel [b]. La pendiente está ajustada a lo que hace el motor real.
double _probabilidadDeGanar(double a, double b) =>
    1 / (1 + exp((b - a) * 0.19));

/// Lo que has hecho en un puñado de partidos.
class TotalesDeCarrera {
  int partidos = 0;
  int puntos = 0;
  int asistencias = 0;
  int rebotes = 0;

  double get ptsPg => partidos == 0 ? 0 : puntos / partidos;
}

/// Cómo le ha ido a tu equipo en una temporada, playoffs incluidos.
class TemporadaDeEquipo {
  final int victorias;
  final int puesto;

  /// 0 no los juega, 1-3 cae en esa ronda, 4 pierde la final, 5 campeón.
  final int rondaPlayoffs;
  final String campeon;
  final TotalesDeCarrera regular;
  final TotalesDeCarrera playoffs;

  const TemporadaDeEquipo({
    required this.victorias,
    required this.puesto,
    required this.rondaPlayoffs,
    required this.campeon,
    required this.regular,
    required this.playoffs,
  });

  bool get esCampeon => rondaPlayoffs == 5;
}

/// Juega la temporada entera de tu equipo. Los [partidosBaja] que te
/// pierdes se juegan igual, pero sin ti; con [bajaEnPlayoffs] tampoco
/// llegas a la eliminatoria (aunque el anillo, si cae, es de todos). Los
/// [descansos] son faltas sueltas, repartidas por el resto del curso.
TemporadaDeEquipo jugarTemporadaDeLiga({
  required Jugador protagonista,
  required Map<String, double> niveles,
  required Random rng,
  int partidosBaja = 0,
  int descansos = 0,
  bool bajaEnPlayoffs = false,
}) {
  final miEquipo = protagonista.equipo;
  final miNivel = niveles[miEquipo] ?? nivelMedioDeLiga;
  final conmigo = _equipo(miEquipo, miNivel, protagonista: protagonista);
  final sinMi = _equipo(miEquipo, miNivel);
  final rivales = {
    for (final n in niveles.entries)
      if (n.key != miEquipo) n.key: _equipo(n.key, n.value),
  };
  final miId = protagonista.id.toString();

  bool ganoA(String rival, bool local, bool juego, TotalesDeCarrera totales) {
    final yo = juego ? conmigo : sinMi;
    final otro = rivales[rival]!;
    final box = sim.simularPartido(
      local: local ? yo : otro,
      visitante: local ? otro : yo,
      seed: rng.nextInt(1 << 31),
    );
    if (juego) {
      final mias = (local ? box.statsLocal : box.statsVisitante)
          .firstWhere((e) => e.jugadorId == miId);
      totales
        ..partidos += 1
        ..puntos += mias.puntos
        ..asistencias += mias.asistencias
        ..rebotes += mias.rebotes;
    }
    return local
        ? box.marcadorLocal > box.marcadorVisitante
        : box.marcadorVisitante > box.marcadorLocal;
  }

  // Temporada regular: la baja es un tramo seguido, en cualquier momento.
  final regular = TotalesDeCarrera();
  final calendario = rivales.keys.toList()..shuffle(rng);
  final inicioBaja =
      rng.nextInt(max(1, partidosPorTemporadaNba - partidosBaja + 1));
  final disponibles = [
    for (var i = 0; i < partidosPorTemporadaNba; i++)
      if (i < inicioBaja || i >= inicioBaja + partidosBaja) i,
  ];
  // Quien se pasa medio año de baja también descansa la mitad.
  final sinJugar = (descansos * disponibles.length / partidosPorTemporadaNba)
      .round();
  final juegoEl = ([...disponibles]..shuffle(rng)).skip(sinJugar).toSet();
  var misVictorias = 0;
  for (var i = 0; i < partidosPorTemporadaNba; i++) {
    if (ganoA(calendario[i % calendario.length], i.isEven, juegoEl.contains(i),
        regular)) {
      misVictorias++;
    }
  }

  // El resto de la liga, por nivel.
  final victorias = <String, double>{
    for (final n in niveles.entries)
      n.key: n.key == miEquipo
          ? misVictorias.toDouble()
          : (partidosPorTemporadaNba *
                      _probabilidadDeGanar(n.value, nivelMedioDeLiga) +
                  _gauss(rng) * 4)
              .clamp(8.0, 74.0),
  };
  List<String> clasificacion(String conferencia) => niveles.keys
      .where((e) => conferenciaPorEquipo[e] == conferencia)
      .toList()
    ..sort((a, b) => victorias[b]!.compareTo(victorias[a]!));

  // Playoffs: ocho por conferencia, al mejor de siete.
  final playoffs = TotalesDeCarrera();
  var miRonda = 0;
  String serie(String a, String b) {
    if (a == miEquipo || b == miEquipo) {
      miRonda++;
      final rival = a == miEquipo ? b : a;
      var gano = 0, pierdo = 0;
      while (gano < 4 && pierdo < 4) {
        ganoA(rival, (gano + pierdo).isEven, !bajaEnPlayoffs, playoffs)
            ? gano++
            : pierdo++;
      }
      return gano == 4 ? miEquipo : rival;
    }
    final p = _probabilidadDeGanar(niveles[a]!, niveles[b]!);
    var deA = 0, deB = 0;
    while (deA < 4 && deB < 4) {
      rng.nextDouble() < p ? deA++ : deB++;
    }
    return deA == 4 ? a : b;
  }

  final finalistas = <String>[];
  for (final conferencia in ['Este', 'Oeste']) {
    final c = clasificacion(conferencia);
    var vivos = [c[0], c[7], c[3], c[4], c[2], c[5], c[1], c[6]];
    while (vivos.length > 1) {
      vivos = [
        for (var i = 0; i < vivos.length; i += 2) serie(vivos[i], vivos[i + 1]),
      ];
    }
    finalistas.add(vivos.single);
  }
  final campeon = serie(finalistas[0], finalistas[1]);
  if (campeon == miEquipo) miRonda = 5;

  return TemporadaDeEquipo(
    victorias: misVictorias,
    puesto:
        clasificacion(conferenciaPorEquipo[miEquipo]!).indexOf(miEquipo) + 1,
    rondaPlayoffs: miRonda,
    campeon: campeon,
    regular: regular,
    playoffs: playoffs,
  );
}
