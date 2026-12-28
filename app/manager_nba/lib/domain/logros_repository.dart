import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'boxscores_serie_repository.dart';
import 'campeones_repository.dart';
import 'conferencias.dart';
import 'contratos_repository.dart';
import 'franquicia_repository.dart';
import 'nueva_temporada_repository.dart';
import 'playoffs_repository.dart';
import 'premios_repository.dart';
import 'salarios.dart';
import 'slots_repository.dart';
import 'tarjeta_temporada_repository.dart';
import 'tipo_premio.dart';
import 'verano_repository.dart';

/// Lo difícil que es un logro.
enum Medalla { bronce, plata, oro }

/// Los logros del modo Franquicia, en el orden en que se enseñan. El `name`
/// es lo que se guarda: no se puede cambiar.
enum Logro {
  // Ganar
  copero(Medalla.bronce),
  primerAnillo(Medalla.plata),
  bicampeon(Medalla.plata),
  doblete(Medalla.oro),
  dinastia(Medalla.oro),
  leyenda(Medalla.oro),
  // Temporada
  apisonadora(Medalla.bronce),
  imparable(Medalla.bronce),
  paliza(Medalla.bronce),
  historico(Medalla.oro),
  // Playoffs
  escoba(Medalla.plata),
  alLimite(Medalla.plata),
  remontada(Medalla.plata),
  milagro(Medalla.oro),
  desdeElBarro(Medalla.oro),
  // Jugadores
  numeroUno(Medalla.bronce),
  fabricaDeMvp(Medalla.bronce),
  alTecho(Medalla.bronce),
  hechoEnCasa(Medalla.plata),
  roboDelDraft(Medalla.plata),
  llenoDePremios(Medalla.plata),
  ojoDeLeyenda(Medalla.oro),
  // Despacho
  delFondoALaCima(Medalla.plata),
  todaUnaVida(Medalla.plata),
  // Campeón, pero a tu manera
  sinTraspasos(Medalla.plata),
  ultimaBala(Medalla.plata),
  sinEstrellas(Medalla.plata),
  guarderia(Medalla.oro),
  ahorrador(Medalla.oro),
  soloCantera(Medalla.oro),
  // Colección, entre todas tus partidas
  maestroTactico(Medalla.plata),
  reyDelEste(Medalla.oro),
  reyDelOeste(Medalla.oro),
  losTreinta(Medalla.oro);

  const Logro(this.medalla);
  final Medalla medalla;
}

/// Con qué estilos de ataque has ganado un anillo se apunta en la misma
/// tabla, con esta clave delante: es el progreso de [Logro.maestroTactico].
const _anilloCon = 'anillo_con_';
const _estilosDeAtaque = 4;

/// Los logros conseguidos en cualquier partida. Viven en el registro
/// compartido, como los trofeos del selector: borrar la partida no los quita.
Future<Map<Logro, LogrosConseguido>> leerLogros() async {
  final db = abrirAjustes();
  final filas = {
    for (final f in await db.select(db.logrosConseguidos).get()) f.clave: f,
  };
  return {
    for (final l in Logro.values)
      l: ?filas[l.name],
  };
}

/// Por dónde vas en los que se consiguen poco a poco entre partidas.
Future<Map<Logro, ({int llevas, int total})>> progresoDeLogros() async {
  final db = abrirAjustes();
  final anillos = await equiposConTituloDelUsuario('nba');
  final copas = await equiposConTituloDelUsuario('ist');
  int deConferencia(String conferencia) =>
      anillos.where((e) => conferenciaPorEquipo[e] == conferencia).length;
  final estilos = await (db.select(db.logrosConseguidos)
        ..where((t) => t.clave.like('$_anilloCon%')))
      .get();
  return {
    Logro.maestroTactico: (llevas: estilos.length, total: _estilosDeAtaque),
    Logro.reyDelEste: (llevas: deConferencia('Este'), total: 15),
    Logro.reyDelOeste: (llevas: deConferencia('Oeste'), total: 15),
    Logro.losTreinta: (llevas: anillos.intersection(copas).length, total: 30),
  };
}

/// Mira cómo está la partida [db], apunta los logros que se acaben de
/// conseguir y los devuelve. Se puede llamar en cualquier momento y las
/// veces que haga falta: cada logro sale una sola vez.
Future<List<Logro>> revisarLogros(AppDatabase db) async {
  final equipo = await leerEquipoFranquicia(db);
  if (equipo == null) return const [];
  final compartido = abrirAjustes();
  final temporada = (await leerTemporada(db)).numero;
  final yaEstaban = (await leerLogros()).keys.toSet();

  /// Devuelve si no estaba ya. Lo decide la base y no lo leído antes, por si
  /// dos pantallas lo miran a la vez.
  Future<bool> apuntar(String clave) async =>
      await compartido.into(compartido.logrosConseguidos).insertReturningOrNull(
            LogrosConseguidosCompanion.insert(
              clave: clave,
              fecha: DateTime.now(),
              equipo: equipo,
              temporada: temporada,
            ),
            mode: InsertMode.insertOrIgnore,
          ) !=
      null;

  final conseguidos = <Logro>{
    ...await _deLaHistoria(db, equipo),
    // Con el año ya cerrado la plantilla es otra (un año más vieja y sin los
    // retirados), así que lo de esta temporada ya no se puede mirar.
    if (await leerVeranoPendiente(db) == null)
      ...await _deEstaTemporada(db, equipo, temporada, apuntar),
  };
  // Después de lo anterior, que puede haber sumado un estilo.
  for (final MapEntry(key: logro, value: p)
      in (await progresoDeLogros()).entries) {
    if (p.llevas >= p.total) conseguidos.add(logro);
  }

  return [
    for (final l in Logro.values)
      if (conseguidos.contains(l) &&
          !yaEstaban.contains(l) &&
          await apuntar(l.name))
        l,
  ];
}

/// Los que salen de lo que la partida guarda para siempre.
Future<Set<Logro>> _deLaHistoria(AppDatabase db, String equipo) async {
  final titulos = await (db.select(db.historialCampeones)
        ..where((t) => t.equipo.equals(equipo)))
      .get();
  final anillos = {
    for (final t in titulos)
      if (t.tipo == 'nba') t.temporada,
  };
  final copas = {
    for (final t in titulos)
      if (t.tipo == 'ist') t.temporada,
  };

  final drafteados = {
    for (final d in await db.select(db.jugadoresDrafteados).get())
      d.jugadorId: d.numero,
  };
  final hallDeLaFama = await db.select(db.hallDeLaFama).get();
  // Los de id negativo son las leyendas reales, que ya venían colgadas.
  final camisetas = await (db.select(db.camisetasRetiradas)
        ..where((t) =>
            t.equipo.equals(equipo) & t.jugadorId.isBiggerOrEqualValue(0)))
      .get();
  final plantilla = await _plantilla(db, equipo);

  return {
    if (copas.isNotEmpty) Logro.copero,
    if (anillos.isNotEmpty) Logro.primerAnillo,
    if (anillos.any(copas.contains)) Logro.doblete,
    if (anillos.any((t) => anillos.contains(t + 1))) Logro.bicampeon,
    if (anillos.any((t) => anillos.containsAll([t + 1, t + 2])))
      Logro.dinastia,
    if (anillos.length >= 10) Logro.leyenda,
    if (drafteados.containsValue(1)) Logro.numeroUno,
    if (hallDeLaFama.any((h) => drafteados.containsKey(h.jugadorId)))
      Logro.ojoDeLeyenda,
    if (camisetas.isNotEmpty) Logro.alTecho,
    if (plantilla.any((j) => (drafteados[j.id] ?? 0) > 30 && j.media >= 85))
      Logro.roboDelDraft,
  };
}

/// Los que dependen de cómo está la temporada en curso.
Future<Set<Logro>> _deEstaTemporada(
  AppDatabase db,
  String equipo,
  int temporada,
  Future<void> Function(String clave) apuntar,
) async {
  final tarjeta = await leerTarjetaDeTemporada(db, equipo);
  final resumen = tarjeta.resumen;
  final series = await leerSeries(db);
  final terminada = series.any((s) => s.etapa == 'finalNBA' && s.ganador != null);
  final mias = series.where((s) => s.ganador == equipo);
  final finalGanada = mias.where((s) => s.etapa == 'finalNBA').firstOrNull;

  // Lo más abajo que has estado en una serie que acabaste ganando.
  var peorDesventaja = 0;
  for (final s in mias) {
    if (s.victoriasA + s.victoriasB < 7) continue;
    var tuyas = 0, suyas = 0;
    for (final b in await leerBoxscoresDeSerie(db,
        origen: 'playoffs', serieId: s.id)) {
      final ganaLocal = b.marcadorLocal > b.marcadorVisitante;
      (b.equipoLocal == equipo) == ganaLocal ? tuyas++ : suyas++;
      if (suyas == 3 && suyas - tuyas > peorDesventaja) {
        peorDesventaja = suyas - tuyas;
      }
    }
  }

  return {
    if (resumen.victorias >= 65) Logro.apisonadora,
    if (resumen.victorias >= 74) Logro.historico,
    if (resumen.mejorRachaGanando >= 15) Logro.imparable,
    if ((resumen.mejorVictoria?.diferencia ?? 0) >= 40) Logro.paliza,
    if (peorDesventaja >= 2) Logro.remontada,
    if (peorDesventaja >= 3) Logro.milagro,
    if (tarjeta.premios.any((p) => p.premio == TipoPremio.mvp))
      Logro.fabricaDeMvp,
    if (await _premiosIndividuales(db, equipo) >= 3) Logro.llenoDePremios,
    if (terminada && temporada >= 20) Logro.todaUnaVida,
    if (finalGanada != null) ...{
      if (finalGanada.victoriasA + finalGanada.victoriasB == 4) Logro.escoba,
      if (finalGanada.victoriasA + finalGanada.victoriasB == 7)
        Logro.alLimite,
      if (series.any((s) =>
          s.etapa.startsWith('playin') &&
          (s.equipoA == equipo || s.equipoB == equipo)))
        Logro.desdeElBarro,
      ...await _delCampeon(db, equipo, temporada, apuntar),
    },
  };
}

/// Con qué equipo se ganó el anillo: hay que mirarlo antes del verano.
Future<Set<Logro>> _delCampeon(
  AppDatabase db,
  String equipo,
  int temporada,
  Future<void> Function(String clave) apuntar,
) async {
  final hoy = await _hoy(db);
  final conElQueJuega = await construirEquipoUsuarioParaFecha(db, equipo, hoy);
  await apuntar('$_anilloCon${conElQueJuega.estilo.ataque.name}');

  final plantilla = await _plantilla(db, equipo);
  final porId = {for (final j in plantilla) j.id: j};
  final rotacion = await leerRotacion(db);
  final alineados =
      rotacion.map((r) => porId[r.jugadorId]).nonNulls.toList();
  final titulares = rotacion
      .where((r) => r.esTitular)
      .map((r) => porId[r.jugadorId])
      .nonNulls
      .toList();
  final drafteados = {
    for (final d in await db.select(db.jugadoresDrafteados).get()) d.jugadorId,
  };
  final franquicia = await db.select(db.franquicia).getSingle();
  final figura = plantilla.isEmpty
      ? null
      : plantilla.reduce((a, b) => a.media >= b.media ? a : b);

  return {
    if (figura != null && drafteados.contains(figura.id)) Logro.hechoEnCasa,
    if (titulares.length == 5 &&
        titulares.every((j) => drafteados.contains(j.id)))
      Logro.soloCantera,
    if (titulares.length == 5 && titulares.every((j) => j.edad > 32))
      Logro.ultimaBala,
    if (alineados.length == 10 && alineados.every((j) => j.edad <= 25))
      Logro.guarderia,
    if (plantilla.every((j) => j.media <= 88)) Logro.sinEstrellas,
    if (franquicia.traspasos == 0) Logro.sinTraspasos,
    if (await masaSalarial(db, equipo) <= topeSalarial) Logro.ahorrador,
    if (await _estuvoEnElFondo(db, equipo, temporada)) Logro.delFondoALaCima,
  };
}

/// Los premios de este año de tus jugadores, sin contar los quintetos.
Future<int> _premiosIndividuales(AppDatabase db, String equipo) async {
  final tuyos = {for (final j in await _plantilla(db, equipo)) j.id};
  final premios = await leerPremios(db);
  return [
    for (final MapEntry(key: tipo, value: ganadores) in premios.entries)
      if (tipo != TipoPremio.primerQuinteto &&
          tipo != TipoPremio.segundoQuinteto)
        ...ganadores,
  ].where((p) => tuyos.contains(p.jugadorId)).length;
}

Future<DateTime> _hoy(AppDatabase db) async {
  final ultimo = await (db.select(db.partidosCalendario)
        ..where((t) => t.jugado.equals(true))
        ..orderBy([(t) => OrderingTerm.desc(t.fecha)])
        ..limit(1))
      .getSingleOrNull();
  return ultimo?.fecha ?? DateTime.now();
}

/// ¿Quedó [equipo] entre los cinco peores alguno de los tres años de antes?
Future<bool> _estuvoEnElFondo(
    AppDatabase db, String equipo, int temporada) async {
  final filas = await (db.select(db.historialTemporadaEquipo)
        ..where((t) => t.temporada.isBetweenValues(temporada - 3, temporada - 1))
        ..orderBy([(t) => OrderingTerm.asc(t.victorias)]))
      .get();
  for (var anio = temporada - 3; anio < temporada; anio++) {
    if (filas
        .where((f) => f.temporada == anio)
        .take(5)
        .any((f) => f.equipo == equipo)) {
      return true;
    }
  }
  return false;
}

Future<List<Jugador>> _plantilla(AppDatabase db, String equipo) =>
    (db.select(db.jugadores)..where((t) => t.equipo.equals(equipo))).get();
