import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/features/modo_carrera/crear_jugador_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<EstadoCarrera?> pump(WidgetTester tester) async {
    // Con la camiseta grande, el formulario entero no cabe en el tamaño de
    // pantalla por defecto de los tests (800x600) sin desplazarse — mismo
    // motivo que start_menu_screen_test.dart usa un tamaño más alto.
    tester.view.physicalSize = const Size(1024, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    EstadoCarrera? creado;
    await tester.pumpWidget(MaterialApp(
      home: CrearJugadorScreen(
        db: db,
        onCreado: (estado) => creado = estado,
      ),
    ));
    await tester.pump();
    return creado;
  }

  testWidgets('la camiseta deja libres las sisas y conserva tirantes y dorsal',
      (tester) async {
    final clave = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      home: Center(child: RepaintBoundary(
        key: clave,
        child: const CamisetaJugador(dorsal: 23, apellido: 'Pérez'),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.text('PÉREZ'), findsOneWidget);
    expect(find.text('23'), findsOneWidget);
    final borde = clave.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final imagen = await borde.toImage();
      final bytes = (await imagen.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      int alfa(double x, double y) => bytes.getUint8(
          ((imagen.height * y).floor() * imagen.width +
              (imagen.width * x).floor()) * 4 + 3);
      // En la altura del hombro no hay mangas y sí dos tirantes.
      expect(alfa(0.10, 0.12), lessThan(20));
      expect(alfa(0.90, 0.12), lessThan(20));
      expect(alfa(0.29, 0.08), greaterThan(200));
      expect(alfa(0.71, 0.08), greaterThan(200));
      // El escote queda abierto; el torso conserva el tejido.
      expect(alfa(0.50, 0.07), lessThan(20));
      expect(alfa(0.50, 0.85), greaterThan(200));
      imagen.dispose();
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('el botón de confirmar empieza apagado sin apellido',
      (WidgetTester tester) async {
    await pump(tester);
    final boton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(boton.onPressed, isNull);
  });

  testWidgets(
      'rellenar apellido y dorsal, elegir posición y nacionalidad, y '
      'confirmar crea la carrera a los 16 años en fase juvenil',
      (WidgetTester tester) async {
    final creado = await pump(tester);
    expect(creado, isNull);

    await tester.enterText(find.byType(TextField).first, 'Pérez');
    await tester.pump();

    // La posición por defecto ya viene marcada (PG); se elige otra para
    // comprobar que la selección de verdad cambia el estado del formulario.
    await tester.tap(find.widgetWithText(ChoiceChip, 'SF'));
    await tester.pump();

    // La cadencia por defecto es "cada año"; se elige "cada 2 años" para
    // comprobar que también viaja hasta la partida guardada.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Cada 2 años'));
    await tester.pump();

    final boton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(boton.onPressed, isNotNull);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final estado = await leerPartidaCarrera(db);
    expect(estado, isNotNull);
    expect(estado!.apellido, 'Pérez');
    expect(estado.posicion, 'SF');
    expect(estado.edad, 16);
    expect(estado.fase, FaseCarrera.juvenil);
    expect(estado.organizacionActual, isNull);
    expect(estado.cadenciaAnios, 2);
  });
}
