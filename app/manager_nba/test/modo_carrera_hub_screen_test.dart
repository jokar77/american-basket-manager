import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/domain/carrera_repository.dart';
import 'package:manager_nba/domain/legado_real_repository.dart';
import 'package:manager_nba/domain/lideres_historicos_repository.dart';
import 'package:manager_nba/shared/numeros.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/features/modo_carrera/modo_carrera_hub_screen.dart';
import 'package:manager_nba/features/modo_carrera/tarjeta_carrera_screen.dart';
import 'package:manager_nba/shared/estilo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  const identidad = IdentidadCarrera(
    apellido: 'Testigo',
    dorsal: 7,
    posicion: 'PG',
    nacionalidad: 'ESP',
  );

  setUp(() async {
    // El histórico pesa demasiado para leerlo dentro de un testWidgets.
    await datosRealesDe('Michael Jordan');
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await importarJugadoresSiHaceFalta(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pump(WidgetTester tester, EstadoCarrera estado) async {
    await tester.pumpWidget(MaterialApp(
      home: ModoCarreraHubScreen(db: db, estadoInicial: estado),
    ));
    await tester.pump();
  }

  testWidgets(
      'en fase juvenil el botón avanza la temporada y avisa del resultado',
      (WidgetTester tester) async {
    final rng = Random(1);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    final estado = (await leerPartidaCarrera(db))!;
    expect(estado.fase, FaseCarrera.juvenil);

    await pump(tester, estado);
    expect(find.text('AVANZAR TEMPORADA'), findsOneWidget);

    await tester.tap(find.text('AVANZAR TEMPORADA'));
    await tester.pumpAndSettle();

    // Antes del resumen, el evento de la temporada: hay que elegir una de
    // sus opciones para que la temporada siga.
    expect(find.byType(OutlinedButton), findsWidgets);
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();

    // El resumen se cierra con el botón "Continuar" del diálogo.
    expect(find.text('CONTINUAR'), findsOneWidget);
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();

    final actualizado = await leerPartidaCarrera(db);
    expect(actualizado!.edad, 17);
  });

  testWidgets('en fase predraft el botón entra al draft y crea la fila real',
      (WidgetTester tester) async {
    final rng = Random(3);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    final estado = (await leerPartidaCarrera(db))!;
    expect(estado.fase, FaseCarrera.predraft);

    await pump(tester, estado);
    expect(find.text('ENTRAR AL DRAFT'), findsOneWidget);

    await tester.tap(find.text('ENTRAR AL DRAFT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();

    final actualizado = await leerPartidaCarrera(db);
    expect(actualizado!.fase, FaseCarrera.nba);
    expect(actualizado.jugadorId, isNotNull);
  });

  testWidgets(
      'en fase nba el botón simula la temporada y actualiza la ficha',
      (WidgetTester tester) async {
    final rng = Random(5);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    await entrarAlDraft(db, random: rng);
    final estado = (await leerPartidaCarrera(db))!;
    expect(estado.fase, FaseCarrera.nba);

    await pump(tester, estado);
    expect(find.text('AVANZAR TEMPORADA'), findsOneWidget);

    await tester.tap(find.text('AVANZAR TEMPORADA'));
    await tester.pumpAndSettle();
    // El evento de la temporada, antes de simular los partidos.
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    // El aviso de fin de temporada: quedarte o traspasarte — se elige la
    // primera opción ("quedarme"), que no dispara el aviso de cambio de
    // equipo.
    expect(find.byType(OutlinedButton), findsNWidgets(3));
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();

    final actualizado = await leerPartidaCarrera(db);
    expect(actualizado!.temporadaNba, 1);
  });

  testWidgets(
      'con cadencia de 2 años, un toque en el botón simula dos temporadas '
      'de golpe y solo pregunta una vez', (WidgetTester tester) async {
    const identidadCadencia2 = IdentidadCarrera(
      apellido: 'Testigo',
      dorsal: 7,
      posicion: 'PG',
      nacionalidad: 'ESP',
      cadenciaAnios: 2,
    );
    final rng = Random(5);
    await crearPartidaCarrera(db, identidadCadencia2, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    await entrarAlDraft(db, random: rng);
    final estado = (await leerPartidaCarrera(db))!;
    expect(estado.fase, FaseCarrera.nba);

    await pump(tester, estado);
    await tester.tap(find.text('AVANZAR TEMPORADA'));
    await tester.pumpAndSettle();
    // Una sola tanda de diálogos, no dos: el evento de la temporada...
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    // ...y la decisión de equipo, también una sola vez.
    expect(find.byType(OutlinedButton), findsNWidgets(3));
    await tester.tap(find.byType(OutlinedButton).first);
    await tester.pumpAndSettle();

    // Pero se han jugado las DOS temporadas de la tanda, no una.
    final actualizado = await leerPartidaCarrera(db);
    expect(actualizado!.temporadaNba, 2);
  });

  testWidgets(
      'en fase retirado solo queda compartir, y se enseña el resumen y la '
      'mejor media de la carrera, no la última', (WidgetTester tester) async {
    final rng = Random(5);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    await entrarAlDraft(db, random: rng);
    // Una sola temporada real (rápida) para tener algo que enseñar en el
    // resumen. Llegar al retiro de verdad puede llevar unas 40 temporadas
    // más — ya probado en modo_carrera_repository_test.dart — así que aquí
    // se fuerza el estado retirado directamente: lo que se prueba es que el
    // hub PINTA bien esa fase, no el camino hasta llegar a ella.
    await avanzarTemporadaNba(db, random: rng);
    final jugadorId = (await leerPartidaCarrera(db))!.jugadorId!;
    await (db.update(db.jugadores)..where((t) => t.id.equals(jugadorId)))
        .write(const JugadoresCompanion(
            retirado: Value(true), media: Value(41)));
    await (db.update(db.partidaCarrera)..where((t) => t.id.equals(0)))
        .write(const PartidaCarreraCompanion(fase: Value('retirado')));

    final estado = (await leerPartidaCarrera(db))!;
    expect(estado.fase, FaseCarrera.retirado);

    await pump(tester, estado);
    await tester.pumpAndSettle();

    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('COMPARTIR MI CARRERA'), findsOneWidget);
    // Los enseñan la línea de tiempo y el resumen final.
    expect(find.text('PTS'), findsWidgets);
    expect(find.text('AST'), findsWidgets);
    expect(find.text('REB'), findsWidgets);
    // Los totales exactos; con una sola temporada no hay puesto histórico.
    final carrera = (await leerCarreraParaFicha(db, jugadorId))!;
    expect(find.text(conSeparadores(carrera.puntos)), findsOneWidget);
    expect(find.textContaining('de la historia'), findsNothing);

    expect(estado.mediaVisible, carrera.mejorMedia);
    expect(tester.widget<PlacaMedia>(find.byType(PlacaMedia).first).media,
        carrera.mejorMedia);
    expect(find.text('41'), findsNothing);

    await tester.tap(find.text('COMPARTIR MI CARRERA'));
    await tester.pumpAndSettle();
    expect(find.byType(TarjetaDeCarreraVista), findsOneWidget);
    expect(find.text('¿PUEDES SUPERARME?'), findsOneWidget);
  });

  testWidgets('una gran carrera presume de sus puestos históricos',
      (WidgetTester tester) async {
    final rng = Random(5);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    await entrarAlDraft(db, random: rng);
    await avanzarTemporadaNba(db, random: rng);
    final jugadorId = (await leerPartidaCarrera(db))!.jugadorId!;
    await (db.update(db.historialEstadisticasJugador)
          ..where((t) => t.jugadorId.equals(jugadorId)))
        .write(const HistorialEstadisticasJugadorCompanion(
      puntosTotales: Value(60000),
      asistenciasTotales: Value(5000),
      rebotesTotales: Value(900),
    ));
    await (db.update(db.partidaCarrera)..where((t) => t.id.equals(0)))
        .write(const PartidaCarreraCompanion(fase: Value('retirado')));

    final puestos = await leerPuestosHistoricos(db, jugadorId);
    expect(puestos.puntos, 1);
    expect(puestos.asistencias, inInclusiveRange(25, 60));
    expect(puestos.rebotes, isNull);

    await pump(tester, (await leerPartidaCarrera(db))!);
    await tester.pumpAndSettle();
    expect(find.text('60.000'), findsOneWidget);
    expect(find.text('5.000'), findsOneWidget);
    expect(find.text('Máximo anotador de la historia'), findsOneWidget);
    expect(find.text('${puestos.asistencias}.º máximo asistente de la historia'),
        findsOneWidget);
    expect(find.textContaining('reboteador'), findsNothing);
  });

  testWidgets('las opciones del evento llevan su pista de riesgo, sin números',
      (WidgetTester tester) async {
    final rng = Random(1);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    await pump(tester, (await leerPartidaCarrera(db))!);
    await tester.tap(find.text('AVANZAR TEMPORADA'));
    await tester.pumpAndSettle();

    expect(find.text('Segura'), findsWidgets);
    expect(find.textContaining(RegExp('rriesgada')), findsWidgets);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('el botón de retirarse sale a los 33 y pide confirmación',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final rng = Random(5);
    await crearPartidaCarrera(db, identidad, random: rng);
    await elegirOrganizacionJuvenil(
        db, ofertasJuvenilesIniciales('ESP').first);
    for (var i = 0; i < edadDeDraft - edadInicialCarrera; i++) {
      await avanzarTemporadaJuvenil(db, random: rng);
    }
    await entrarAlDraft(db, random: rng);
    await avanzarTemporadaNba(db, random: rng);
    await pump(tester, (await leerPartidaCarrera(db))!);
    expect(find.text('Retirarme'), findsNothing);

    final jugadorId = (await leerPartidaCarrera(db))!.jugadorId!;
    await (db.update(db.jugadores)..where((t) => t.id.equals(jugadorId)))
        .write(const JugadoresCompanion(edad: Value(34)));
    await tester.pumpWidget(const SizedBox());
    await pump(tester, (await leerPartidaCarrera(db))!);

    await tester.tap(find.text('Retirarme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEGUIR JUGANDO'));
    await tester.pumpAndSettle();
    expect((await leerPartidaCarrera(db))!.fase, FaseCarrera.nba);

    await tester.tap(find.text('Retirarme').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('RETIRARME'));
    // El Salón de la Fama lee un asset, y eso es E/S de verdad: el reloj
    // falso del test no la hace avanzar solo.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    // La tarjeta para compartir sale sola, y al cerrarla vuelves al resumen.
    expect(find.byType(TarjetaCarreraScreen), findsOneWidget);
    await tester.tap(find.text('CERRAR'));
    await tester.pumpAndSettle();
    expect((await leerPartidaCarrera(db))!.fase, FaseCarrera.retirado);
    expect(find.text('AVANZAR TEMPORADA'), findsNothing);
  });
}
