import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/entrenadores_importer.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/draft_repository.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/domain/nueva_temporada_repository.dart';
import 'package:manager_nba/domain/playoffs_repository.dart';
import 'package:manager_nba/domain/slots_repository.dart';
import 'package:manager_nba/domain/verano_repository.dart';
import 'package:manager_nba/features/hub/home_hub_screen.dart';
import 'package:manager_nba/features/mercado/renovaciones_screen.dart';
import 'package:manager_nba/features/temporada/draft_screen.dart';
import 'package:manager_nba/i18n/textos.dart';
import 'package:manager_nba/shared/navegacion.dart';
import 'package:material_ui/material_ui.dart';

/// Cerrar el juego en mal momento no puede estropear una partida. Cada caso
/// de aquí la rompía de verdad.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory carpeta;
  late AppDatabase db;

  AppDatabase abrir() => AppDatabase.forTesting(
      NativeDatabase(File('${carpeta.path}/partida.sqlite')));

  /// Lo que hace el sistema al matar la app: se pierde todo menos el fichero.
  Future<void> cerrarYVolverAAbrir() async {
    await db.close();
    db = abrir();
  }

  Future<void> llegarAPlayoffs() async {
    await crearFranquicia(db, 'LAL');
    final rng = Random(3);
    for (final e in await db.select(db.resultadoTemporada).get()) {
      final v = 20 + rng.nextInt(43);
      await (db.update(db.resultadoTemporada)
            ..where((t) => t.equipo.equals(e.equipo)))
          .write(ResultadoTemporadaCompanion(
              victorias: Value(v), derrotas: Value(82 - v)));
    }
    await sembrarPlayoffs(db);
  }

  Future<Map<int, int>> edades() async => {
        for (final j in await db.select(db.jugadores).get())
          if (!j.retirado) j.id: j.edad,
      };

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    almacenDeSlots = AlmacenDeSlotsEnMemoria();
    carpeta = Directory.systemTemp.createTempSync();
    db = abrir();
    await importarJugadoresSiHaceFalta(db, random: Random(1));
    await importarEntrenadoresSiHaceFalta(db);
  });
  tearDown(() async {
    await db.close();
    carpeta.deleteSync(recursive: true);
  });

  group('cambio de temporada interrumpido', () {
    test('volver a cerrar el mismo año no envejece a la liga otra vez',
        () async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      final cierre = await cerrarTemporada(db, random: Random(7));
      final antes = await edades();
      final prospectos = (await prospectosDisponibles(db)).length;
      final historial = (await db.select(db.historialTemporadaEquipo).get()).length;

      await cerrarYVolverAAbrir();
      final otraVez = await cerrarTemporada(db, random: Random(8));

      expect(await edades(), antes);
      expect((await prospectosDisponibles(db)).length, prospectos);
      expect((await db.select(db.historialTemporadaEquipo).get()).length,
          historial);
      // Y lo que cuentan las pantallas también vuelve entero.
      expect(otraVez.temporadaCerrada, cierre.temporadaCerrada);
      expect(otraVez.retirados.map((r) => (r.jugadorId, r.nombre, r.edad)),
          cierre.retirados.map((r) => (r.jugadorId, r.nombre, r.edad)));
      expect(otraVez.nuevosEnHallDeLaFama, cierre.nuevosEnHallDeLaFama);
      expect(otraVez.nuevasCamisetasRetiradas, cierre.nuevasCamisetasRetiradas);
    });

    test('dos cierres a la vez cuentan como uno', () async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      await Future.wait([cerrarTemporada(db), cerrarTemporada(db)]);
      expect((await prospectosDisponibles(db)).length, 60);
    });

    test('un draft a medias recuerda lo ya elegido', () async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      await cerrarTemporada(db, random: Random(7));
      final hechas = await avanzarDraftHastaElTurnoDe(db, 'LAL');
      expect(hechas, isNotEmpty);

      await cerrarYVolverAAbrir();
      final leidas = await eleccionesDelDraft(db);
      expect(
          leidas.map((r) => (r.numeroDeEleccion, r.jugadorId, r.equipo)),
          hechas.map((r) => (r.numeroDeEleccion, r.jugadorId, r.equipo)));
    });

    test('tras generar la temporada, se retoma sin repetirla', () async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      final cierre = await cerrarTemporada(db, random: Random(7));
      final rookies = await avanzarDraftHastaElTurnoDe(db, null);
      final resumen =
          await finalizarPretemporada(db, cierre, rookies, random: Random(7));

      await cerrarYVolverAAbrir();
      final verano = (await leerVeranoPendiente(db))!;
      expect(verano.paso, PasoDelVerano.entrenador);
      expect(verano.resumen!.temporadaNueva, resumen.temporadaNueva);
      expect(verano.resumen!.mejoresDelDraft.map((r) => r.nombre),
          resumen.mejoresDelDraft.map((r) => r.nombre));
      expect(verano.resumen!.traspasosDeLaLiga.map((t) => t.resumen),
          resumen.traspasosDeLaLiga.map((t) => t.resumen));

      await finalizarPretemporada(db, cierre, rookies);
      expect((await leerTemporada(db)).numero, 2);
    });

    test('el cambio entero no deja nada pendiente', () async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      await empezarNuevaTemporada(db, random: Random(7));
      expect(await leerVeranoPendiente(db), isNull);
    });

    test('una partida que ya estaba a medias antes de esta versión', () async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      await cerrarTemporada(db, random: Random(7));
      await db.delete(db.veranoEnCurso).go();
      final antes = await edades();

      final verano = (await leerVeranoPendiente(db))!;
      expect(verano.paso, PasoDelVerano.patrocinadores);
      await cerrarTemporada(db);
      expect(await edades(), antes);
    });
  });

  testWidgets('el menú retoma el verano donde iba, y "atrás" no se lo salta',
      (tester) async {
    await tester.runAsync(() async {
      await llegarAPlayoffs();
      await simularPlayoffsCompletos(db, semilla: 5);
      await cerrarTemporada(db, random: Random(7));
      await avanzarVerano(db, PasoDelVerano.renovaciones);
    });

    Future<void> esperarA(Finder f) async {
      for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 500));
    }

    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(Idiomas(
      textos: textosDe(Idioma.values.first),
      child: MaterialApp(
        navigatorKey: nav,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          settings: const RouteSettings(name: RutasPrincipales.hub),
          builder: (_) => HomeHubScreen(db: db, equipo: 'LAL'),
        ),
      ),
    ));
    await esperarA(find.byType(RenovacionesScreen));
    expect(find.byType(RenovacionesScreen), findsOneWidget);

    await nav.currentState!.maybePop();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RenovacionesScreen), findsOneWidget);
    expect(find.byType(DraftScreen), findsNothing);

    await tester.tap(find.byType(FilledButton).last);
    await esperarA(find.byType(DraftScreen));
    expect(find.byType(DraftScreen), findsOneWidget);
    await tester.runAsync(() async {
      expect((await leerVeranoPendiente(db))!.paso, PasoDelVerano.draft);
    });
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
  });

  group('playoffs', () {
    test('un bracket que se quedó sin Final se desatasca', () async {
      await llegarAPlayoffs();
      while (true) {
        final jugables = await seriesJugablesAhora(db);
        if (jugables.length == 1 &&
            jugables.single.etapa == 'finalConferencia') {
          // Lo que quedaba en disco al cerrar entre las dos escrituras.
          await (db.update(db.seriesPlayoffs)
                ..where((t) => t.id.equals(jugables.single.id)))
              .write(SeriesPlayoffsCompanion(
                  ganador: Value(jugables.single.equipoA),
                  victoriasA: const Value(4)));
          break;
        }
        await simularPartidoDeSerie(db, jugables.first.id, semilla: 9);
      }
      expect(await seriesJugablesAhora(db), isEmpty);

      await repararPlayoffs(db);
      await simularPlayoffsCompletos(db, semilla: 9);
      expect(await sePuedeEmpezarNuevaTemporada(db), isTrue);

      // Sobre un bracket sano no cambia nada ni regala otro anillo.
      final series = await leerSeries(db);
      await repararPlayoffs(db);
      expect(await leerSeries(db), series);
      expect(await db.select(db.historialCampeones).get(), hasLength(1));
    });
  });

  test('una partida de la versión anterior (esquema 32) se abre igual',
      () async {
    await crearFranquicia(db, 'LAL');
    await db.customStatement('DROP TABLE verano_en_curso');
    await db.customStatement('ALTER TABLE draft_en_curso DROP COLUMN elegidos');
    await db.customStatement('ALTER TABLE franquicia DROP COLUMN estilo');
    await db.customStatement('ALTER TABLE franquicia DROP COLUMN tutorial');
    await db
        .customStatement('ALTER TABLE franquicia DROP COLUMN traspasos');
    await db.customStatement('DROP TABLE jugadores_drafteados');
    await db.customStatement('DROP TABLE logros_conseguidos');
    await db.customStatement('PRAGMA user_version = 32');

    await cerrarYVolverAAbrir();
    expect(await leerEquipoFranquicia(db), 'LAL');
    expect(await leerVeranoPendiente(db), isNull);
    expect(await db.select(db.draftEnCurso).get(), isEmpty);
  });

  group('ranuras', () {
    const identidad = IdentidadCarrera(
        apellido: 'Test', dorsal: 7, posicion: 'PG', nacionalidad: 'ESP');

    test('empezar encima de otra partida no deja nada de la anterior',
        () async {
      await crearFranquicia(db, 'LAL');
      await nuevaFranquicia(db);
      expect(await leerEquipoFranquicia(db), isNull);

      await crearPartidaCarrera(db, identidad);
      await db.into(db.historialTemporadaJuvenil).insert(
          HistorialTemporadaJuvenilCompanion.insert(
              edad: 16,
              organizacion: 'VIEJA',
              media: 45,
              ptsPg: 1,
              astPg: 1,
              trbPg: 1));
      await db.into(db.efectosDeEvento).insert(EfectosDeEventoCompanion.insert(
          clave: 'x', etiqueta: 'x', factor: 1, partidosRestantes: 3));

      await nuevaFranquicia(db);
      expect(await leerPartidaCarrera(db), isNull);
      expect(await db.select(db.historialTemporadaJuvenil).get(), isEmpty);
      expect(await db.select(db.efectosDeEvento).get(), isEmpty);
    });

    test('cerrar el juego en la alineación inicial no deja sin quinteto',
        () async {
      await crearFranquicia(db, 'LAL');
      expect(await db.select(db.rotacionJugador).get(), isEmpty);
      await asegurarRotacion(db, 'LAL');
      final puesta = await db.select(db.rotacionJugador).get();
      expect(puesta, isNotEmpty);
      await asegurarRotacion(db, 'LAL');
      expect(await db.select(db.rotacionJugador).get(), puesta);
    });
  });
}
