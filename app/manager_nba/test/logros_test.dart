import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/boxscores_serie_repository.dart';
import 'package:manager_nba/domain/campeones_repository.dart';
import 'package:manager_nba/domain/conferencias.dart';
import 'package:manager_nba/domain/draft_repository.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/logros_repository.dart';
import 'package:manager_nba/domain/slots_repository.dart';
import 'package:manager_nba/domain/tipo_premio.dart';
import 'package:manager_nba/domain/traspasos_repository.dart';
import 'package:manager_nba/features/logros/aviso_de_logros.dart';
import 'package:manager_nba/features/logros/logros_screen.dart';
import 'package:manager_nba/i18n/textos.dart';
import 'package:manager_nba/shared/estilo.dart';

import 'tipografia_de_prueba.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;

  Future<void> partidaNueva([String equipo = 'CLE']) async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await importarJugadoresSiHaceFalta(db);
    await crearFranquicia(db, equipo);
    final plantilla = await (db.select(db.jugadores)
          ..where((t) => t.equipo.equals(equipo)))
        .get();
    await guardarRotacion(db, generarRotacionAutomatica(plantilla));
  }

  setUp(() async {
    almacenDeSlots = AlmacenDeSlotsEnMemoria();
    await partidaNueva();
  });
  tearDown(() => db.close());

  /// Una serie de playoffs de CLE ya jugada: [orden] dice partido a partido
  /// si la ganó.
  Future<void> serie(String etapa, List<bool> orden) async {
    final ganadas = orden.where((g) => g).length;
    final perdidas = orden.length - ganadas;
    final id = await db.into(db.seriesPlayoffs).insert(
          SeriesPlayoffsCompanion.insert(
            conferencia: etapa == 'finalNBA' ? 'Final' : 'Este',
            ronda: 4,
            etapa: etapa,
            equipoA: 'CLE',
            equipoB: 'OKC',
            seedA: 1,
            seedB: 1,
            victoriasA: Value(ganadas),
            victoriasB: Value(perdidas),
            ganador: Value(ganadas > perdidas ? 'CLE' : 'OKC'),
          ),
        );
    for (final (i, gana) in orden.indexed) {
      final local = i.isEven;
      await guardarBoxscoreDeSerie(db,
          origen: 'playoffs',
          serieId: id,
          boxscore: sim.Boxscore(
            equipoLocal: local ? 'CLE' : 'OKC',
            equipoVisitante: local ? 'OKC' : 'CLE',
            marcadorLocal: gana == local ? 110 : 100,
            marcadorVisitante: gana == local ? 100 : 110,
            statsLocal: const [],
            statsVisitante: const [],
            parcialesLocal: const [],
            parcialesVisitante: const [],
          ));
    }
  }

  Future<void> titulo(String tipo, int temporada) =>
      db.into(db.historialCampeones).insert(HistorialCampeonesCompanion.insert(
          equipo: 'CLE',
          tipo: tipo,
          fecha: DateTime(2026),
          temporada: Value(temporada),
          logradoPorUsuario: const Value(true)));

  test('una partida recién empezada no trae ningún logro', () async {
    expect(await revisarLogros(db), isEmpty);
  });

  test('cada logro sale una vez y sobrevive a la partida', () async {
    await titulo('nba', 1);
    expect(await revisarLogros(db), [Logro.primerAnillo]);
    expect(await revisarLogros(db), isEmpty);

    await db.close();
    await partidaNueva('BOS');
    expect(await revisarLogros(db), isEmpty);
    final guardado = (await leerLogros())[Logro.primerAnillo]!;
    expect(guardado.equipo, 'CLE');
  });

  test('dos revisiones a la vez no lo celebran dos veces', () async {
    await titulo('nba', 1);
    final [a, b] = await Future.wait([revisarLogros(db), revisarLogros(db)]);
    expect([...a, ...b], [Logro.primerAnillo]);
  });

  test('los de títulos: doblete, bicampeonato y dinastía', () async {
    await titulo('ist', 1);
    await titulo('nba', 2);
    await titulo('nba', 4);
    expect(await revisarLogros(db), [Logro.copero, Logro.primerAnillo]);

    await titulo('nba', 3);
    expect(await revisarLogros(db), [Logro.bicampeon, Logro.dinastia]);

    await titulo('ist', 4);
    expect(await revisarLogros(db), [Logro.doblete]);
  });

  test('las remontadas miran el orden de los partidos', () async {
    // En el séptimo, pero sin haber estado nunca 3-1 abajo.
    await serie('ronda1_1v8', [true, false, true, false, true, false, true]);
    expect(await revisarLogros(db), isEmpty);
    await serie('semis_a', [false, true, false, false, true, true, true]);
    expect(await revisarLogros(db), [Logro.remontada]);
    await serie(
        'finalConferencia', [false, false, false, true, true, true, true]);
    expect(await revisarLogros(db), [Logro.milagro]);
  });

  test('el campeón: 4-0, desde el play-in y con qué plantilla', () async {
    await serie('playin_final', [true]);
    await db.update(db.jugadores).write(
        const JugadoresCompanion(edad: Value(24), media: Value(80)));
    await (db.update(db.jugadores)..where((t) => t.equipo.equals('CLE')))
        .write(const JugadoresCompanion(salario: Value(1000000)));
    await serie('finalNBA', [true, true, true, true]);

    expect(await revisarLogros(db), [
      Logro.escoba,
      Logro.desdeElBarro,
      Logro.sinTraspasos,
      Logro.sinEstrellas,
      Logro.guarderia,
      Logro.ahorrador,
    ]);
    // Y queda apuntado un estilo de ataque.
    expect((await progresoDeLogros())[Logro.maestroTactico]!.llevas, 1);
  });

  test('con veteranos, y con cinco titulares del draft', () async {
    final titulares =
        (await leerRotacion(db)).where((r) => r.esTitular).toList();
    for (final r in titulares) {
      await db.into(db.jugadoresDrafteados).insert(
          JugadoresDrafteadosCompanion.insert(
              jugadorId: Value(r.jugadorId), numero: 20));
    }
    await db.update(db.jugadores).write(const JugadoresCompanion(
        edad: Value(33), media: Value(90), salario: Value(50000000)));
    await (db.update(db.jugadores)
          ..where((t) => t.id.equals(titulares.first.jugadorId)))
        .write(const JugadoresCompanion(media: Value(95)));
    await serie(
        'finalNBA', [true, false, true, false, true, false, true]);
    expect(await revisarLogros(db), [
      Logro.alLimite,
      Logro.hechoEnCasa,
      Logro.sinTraspasos,
      Logro.ultimaBala,
      Logro.soloCantera,
    ]);
  });

  test('un traspaso tuyo cuenta; uno de la CPU, no', () async {
    Future<int?> hechos() async =>
        (await db.select(db.franquicia).getSingle()).traspasos;
    Future<void> cambio(String a, String b) async {
      Future<int> uno(String e) async => (await (db.select(db.jugadores)
                ..where((t) => t.equipo.equals(e))
                ..limit(1))
              .getSingle())
          .id;
      await ejecutarTraspaso(db,
          equipoUsuario: a,
          equipoRival: b,
          tuyos: [await uno(a)],
          suyos: [await uno(b)],
          respetarFechaLimite: false);
    }

    await cambio('BOS', 'LAL');
    expect(await hechos(), 0);
    await cambio('CLE', 'LAL');
    expect(await hechos(), 1);

    await serie('finalNBA', [true, true, true, true]);
    expect(await revisarLogros(db), isNot(contains(Logro.sinTraspasos)));
  });

  test('del draft se recuerda solo lo que eliges tú', () async {
    await iniciarDraft(db, anioDraft: 2026, ordenDeEleccion: [
      'CLE',
      for (final e in conferenciaPorEquipo.keys)
        if (e != 'CLE') e,
    ]);
    await avanzarDraftHastaElTurnoDe(db, 'CLE');
    final numero = await numeroDeEleccionActual(db);
    await elegirEnDraft(db, (await prospectosDisponibles(db)).first.id);
    await elegirPorLaCpu(db);

    final apuntados = await db.select(db.jugadoresDrafteados).get();
    expect(apuntados.single.numero, numero);
    expect((await revisarLogros(db)).contains(Logro.numeroUno), numero == 1);
  });

  test('los de tu cantera: el robo del draft y el Hall of Fame', () async {
    final j = await (db.select(db.jugadores)
          ..where((t) => t.equipo.equals('CLE'))
          ..limit(1))
        .getSingle();
    await (db.update(db.jugadores)..where((t) => t.id.equals(j.id)))
        .write(const JugadoresCompanion(media: Value(85)));
    await db.into(db.jugadoresDrafteados).insert(
        JugadoresDrafteadosCompanion.insert(
            jugadorId: Value(j.id), numero: 31));
    expect(await revisarLogros(db), [Logro.roboDelDraft]);

    await db.into(db.hallDeLaFama).insert(HallDeLaFamaCompanion.insert(
        jugadorId: j.id,
        nombreJugador: j.nombreFicticio,
        temporadaIngreso: 9,
        puntuacion: 100));
    expect(await revisarLogros(db), [Logro.ojoDeLeyenda]);
  });

  test('los premios cuentan si son de los tuyos, y los quintetos no',
      () async {
    Future<int> de(String equipo) async => (await (db.select(db.jugadores)
              ..where((t) => t.equipo.equals(equipo))
              ..limit(1))
            .getSingle())
        .id;
    Future<void> premio(TipoPremio tipo, String equipo) async =>
        db.into(db.premiosTemporada).insert(PremiosTemporadaCompanion.insert(
            tipo: tipo.name, jugadorId: await de(equipo)));

    await premio(TipoPremio.mvp, 'BOS');
    await premio(TipoPremio.mejorDefensor, 'CLE');
    await premio(TipoPremio.masMejorado, 'CLE');
    await premio(TipoPremio.primerQuinteto, 'CLE');
    expect(await revisarLogros(db), isEmpty);
    await premio(TipoPremio.mvpAllStar, 'CLE');
    expect(await revisarLogros(db), [Logro.llenoDePremios]);
  });

  test('del fondo a la cima, como mucho en tres años', () async {
    Future<void> anio(int temporada, int victorias) => db.batch((b) {
          b.insertAll(db.historialTemporadaEquipo, [
            for (final e in conferenciaPorEquipo.keys)
              HistorialTemporadaEquipoCompanion.insert(
                  temporada: temporada,
                  equipo: e,
                  victorias: e == 'CLE' ? victorias : 41,
                  derrotas: e == 'CLE' ? 82 - victorias : 41),
          ]);
        });
    Future<void> vasPor(int temporada) => db
        .into(db.temporada)
        .insertOnConflictUpdate(TemporadaCompanion.insert(
            id: const Value(0),
            numero: Value(temporada),
            anioInicio: 2024 + temporada));

    await anio(1, 15);
    for (final t in [2, 3, 4]) {
      await anio(t, 50);
    }
    await serie('finalNBA', [true, true, true, true]);
    await vasPor(5);
    expect(await revisarLogros(db), isNot(contains(Logro.delFondoALaCima)));
    await vasPor(4);
    expect(await revisarLogros(db), [Logro.delFondoALaCima]);
  });

  test('los de colección suman entre partidas', () async {
    final oeste = [
      for (final MapEntry(:key, :value) in conferenciaPorEquipo.entries)
        if (value == 'Oeste') key,
    ];
    for (final (i, equipo) in oeste.indexed) {
      await db.update(db.franquicia).write(
          FranquiciaCompanion(equipo: Value(equipo)));
      await registrarCampeon(db, equipo: equipo, tipo: 'nba');
      final nuevos = await revisarLogros(db);
      expect(nuevos.contains(Logro.reyDelOeste), i == 14);
    }
    expect((await progresoDeLogros())[Logro.reyDelEste]!.llevas, 0);
  });

  for (final idioma in Idioma.values) {
    testWidgets('el aviso y la lista caben en $idioma', (tester) async {
      await cargarTipografiaDelJuego();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await titulo('nba', 1);
      await titulo('ist', 1);

      late BuildContext contexto;
      await tester.pumpWidget(Idiomas(
        textos: textosDe(idioma),
        child: MaterialApp(
          home: Builder(builder: (context) {
            contexto = context;
            return const Scaffold();
          }),
        ),
      ));
      final textos = textosDe(idioma);
      /// La base de datos va con el reloj de verdad, no con el de la prueba.
      Future<void> esperarA(Finder algo) async {
        for (var i = 0; i < 100 && algo.evaluate().isEmpty; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
        }
        await tester.pump(const Duration(seconds: 1));
      }

      await tester.runAsync(() async {
        celebrarLogros(contexto, db);
      });
      await esperarA(find.text(textos.logroConseguido(3)));
      expect(find.text(textos.logroConseguido(3)), findsOneWidget);
      expect(find.text(textos.logro(Logro.doblete).titulo), findsOneWidget);
      await tester.tap(find.byType(BotonDialogoPrincipal));
      await tester.pumpAndSettle();

      Navigator.of(contexto).push(MaterialPageRoute<void>(
          builder: (_) => const LogrosScreen()));
      await esperarA(find.text(textos.medalla(Medalla.bronce).toUpperCase()));
      await tester.scrollUntilVisible(
          find.text(textos.logro(Logro.losTreinta).titulo), 300);
      expect(find.text(textos.nDeTotal(0, 30)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
