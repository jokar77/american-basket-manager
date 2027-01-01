import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/permisos.dart';
import 'package:manager_nba/domain/slots_repository.dart';
import 'package:manager_nba/domain/tutorial_repository.dart';
import 'package:manager_nba/features/inicio/start_menu_screen.dart';
import 'package:manager_nba/features/tienda/comprar_screen.dart';
import 'package:manager_nba/main.dart' show routeObserver;

/// Apunta cuándo se cierra una ranura, para cazar los cierres con una
/// pantalla todavía usándola: en el juego de verdad eso es quedarse
/// cargando para siempre.
class _AlmacenQueApunta extends AlmacenDeSlotsEnMemoria {
  int cierres = 0;

  @override
  Future<void> cerrar(AppDatabase db) async => cierres++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _AlmacenQueApunta almacen;

  setUp(() {
    // Las ranuras del menú son ficheros SQLite en la carpeta de documentos;
    // en un test no hay ni carpeta ni `path_provider`, así que se sustituye
    // el almacén por uno en memoria que se comporta igual.
    almacen = _AlmacenQueApunta();
    almacenDeSlots = almacen;
  });

  tearDown(() async {
    await almacen.cerrarTodo();
    almacenDeSlots = AlmacenDeSlotsEnDisco();
    permisos = Permisos();
  });

  /// Deja la ranura [slot] con una partida de [equipo] ya empezada. Es E/S
  /// real (asset + sqlite), así que va fuera de la zona "fake async" de
  /// testWidgets — dentro de ella un await sobre E/S real nunca completa.
  Future<void> partidaEn(int slot, String equipo) async {
    final db = abrirSlot(slot);
    await importarJugadoresSiHaceFalta(db);
    await crearFranquicia(db, equipo);
  }

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 1366);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [routeObserver],
      home: const StartMenuScreen(),
    ));
    await tester.pump();
    await tester.pump();
  }

  /// Las ranuras ya no están a la vista de entrada: el menú son tres
  /// opciones y hay que pedirlas. Esto abre la lista.
  /// Los botones del rediseño rotulan en MAYÚSCULAS (ver `mayus` en
  /// shared/estilo.dart); por dentro siguen siendo los de Material, así que
  /// el tipo de widget sigue valiendo para señalarlos.
  Future<void> abrirRanuras(WidgetTester tester, String desde) async {
    await tester.tap(find.widgetWithText(OutlinedButton, desde));
    await tester.pump();
  }

  /// Sin partidas, el modo franquicia pregunta antes por el tutorial.
  Future<void> primeraFranquicia(WidgetTester tester,
      {String respuesta = 'NO HACE FALTA'}) async {
    await tester.tap(find.widgetWithText(FilledButton, 'NUEVA PARTIDA'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'MODO FRANQUICIA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(respuesta));
    await tester.pumpAndSettle();
  }

  testWidgets('sin ninguna partida el menú solo ofrece empezar y ajustes; '
      'las ranuras aparecen al pedir una nueva partida',
      (WidgetTester tester) async {
    await pump(tester);

    // El menú corto: nada de ranuras a la vista.
    expect(find.text('Ranura vacía'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'CONTINUAR'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'CARGAR PARTIDA'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'NUEVA PARTIDA'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'LOGROS Y LEGADO'), findsOneWidget);
    expect(find.text('MODO FRANQUICIA'), findsNothing);
    expect(find.text('MODO JUGADOR'), findsNothing);
    expect(find.text('MODO ENTRENADOR'), findsNothing);

    await primeraFranquicia(tester);
    expect(find.text('Ranura vacía'), findsNWidgets(numeroDeSlots));
    expect(find.widgetWithText(OutlinedButton, 'EMPEZAR'),
        findsNWidgets(numeroDeSlots));
  });

  testWidgets('el menú de progreso agrupa gestión, jugador y Salón de la Fama',
      (tester) async {
    await pump(tester);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('LOGROS DE JUGADOR'), findsNothing);
    await tester.tap(find.text('LOGROS Y LEGADO'));
    await tester.pumpAndSettle();
    expect(find.text('LOGROS DE GESTIÓN'), findsOneWidget);
    expect(find.text('LOGROS DE JUGADOR'), findsOneWidget);
    expect(find.text('SALÓN DE LA FAMA'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('SALÓN DE LA FAMA'));
    await tester.runAsync(() async {
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('Aún no tienes ningún jugador en el Salón de la Fama.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('con una partida guardada el menú ofrece continuar y cargar, y '
      'cargar enseña equipo, temporada y récord',
      (WidgetTester tester) async {
    await tester.runAsync(() => partidaEn(2, 'DEN'));
    await pump(tester);

    expect(find.widgetWithText(FilledButton, 'CONTINUAR'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'CARGAR PARTIDA'),
        findsOneWidget);

    await abrirRanuras(tester, 'CARGAR PARTIDA');
    expect(find.text('PARTIDA 2'), findsOneWidget);
    expect(find.textContaining('DENVER'), findsOneWidget);
    expect(find.textContaining('temporada 1'), findsOneWidget);
    // El récord ya no es una frase: es un rótulo y una cifra grande.
    expect(find.text('RÉCORD'), findsOneWidget);
    expect(find.text('0-0'), findsOneWidget);
    expect(find.text('Ranura vacía'), findsNWidgets(numeroDeSlots - 1));
  });

  testWidgets('empezar una partida en otra ranura no toca la que ya tenías',
      (WidgetTester tester) async {
    await tester.runAsync(() async {
      await partidaEn(1, 'DEN');
      await partidaEn(2, 'BOS');
    });
    await pump(tester);
    await abrirRanuras(tester, 'CARGAR PARTIDA');

    expect(find.textContaining('DENVER'), findsOneWidget);
    expect(find.textContaining('BOSTON'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'CONTINUAR'), findsNWidgets(2));
  });

  testWidgets('borrar una ranura pide confirmación y la deja libre sin '
      'tocar la otra partida', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await partidaEn(1, 'DEN');
      await partidaEn(3, 'BOS');
    });
    await pump(tester);
    await abrirRanuras(tester, 'CARGAR PARTIDA');

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pump();
    expect(find.text('¿Borrar la partida 1?'), findsOneWidget);

    // Cancelar no borra nada.
    // También en mayúsculas: es un BotonDialogoSecundario.
    await tester.tap(find.text('CANCELAR'));
    await tester.pump();
    expect(find.textContaining('DENVER'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pump();
    // El botón de confirmar borrado va en mayúsculas desde que se
    // convirtió a `BotonDialogoPrincipal` (ver shared/estilo.dart).
    await tester.tap(find.widgetWithText(FilledButton, 'BORRAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('DENVER'), findsNothing);
    expect(find.textContaining('BOSTON'), findsOneWidget,
        reason: 'la otra partida es intocable');
  });

  testWidgets('continuar entra al menú principal de esa partida',
      (WidgetTester tester) async {
    await tester.runAsync(() => partidaEn(1, 'DEN'));
    await pump(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'CONTINUAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // El menú principal rotula sus destinos en mayúsculas.
    expect(find.text('CALENDARIO'), findsOneWidget);
  });

  testWidgets(
      'tocar una ranura bloqueada abre el aviso y de ahí se llega a comprar',
      (WidgetTester tester) async {
    permisos = Permisos(edicion: Edicion.gratis);
    await pump(tester);

    // Igual que en "sin ninguna partida...": hay que pedir empezar una
    // nueva para que se vean las tres ranuras. Con `Edicion.gratis` la 2 y
    // la 3 salen bloqueadas (ver `ranurasDisponibles` en
    // slots_repository.dart).
    await primeraFranquicia(tester);
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.lock_outline).first);
    await tester.pumpAndSettle();

    expect(find.text('Esto es de la versión completa'), findsOneWidget);

    await tester.tap(find.text('VER LA VERSIÓN COMPLETA'));
    await tester.pumpAndSettle();

    expect(find.byType(ComprarScreen), findsOneWidget);
  });

  group('empezar una partida sin que se atasque', () {
    // Lo que otro test dejó a medio cargar en la caché de assets no termina
    // nunca en este.
    setUp(rootBundle.clear);

    /// Aquí hay E/S de verdad (assets y sqlite) detrás de cada toque.
    Future<void> esperar(WidgetTester tester, Finder buscado) async {
      for (var i = 0; i < 800 && buscado.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(buscado, findsWidgets);
      // Y que acabe la transición, o los toques caen en saco roto.
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> elegirEquipo(WidgetTester tester, String nombre,
        {int toques = 1}) async {
      await esperar(tester, find.text(nombre));
      await tester.tap(find.text(nombre));
      final elegir = find.text('ELEGIR ESTE EQUIPO');
      await esperar(tester, elegir);
      for (var i = 0; i < toques; i++) {
        await tester.tap(elegir);
      }
      await esperar(tester, find.text('ALINEAR AUTOMÁTICAMENTE'));
    }

    Future<void> atras(WidgetTester tester) async {
      await tester.tap(find.byType(BackButton).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('doble toque al elegir equipo', (tester) async {
      await pump(tester);
      await primeraFranquicia(tester);
      await tester.tap(find.text('EMPEZAR').first);

      final cierresAntes = almacen.cierres;
      await elegirEquipo(tester, 'HEWKS', toques: 2);
      expect(tester.takeException(), isNull);
      expect(almacen.cierres, cierresAntes);
    });

    testWidgets('con tutorial, cada pantalla se explica al llegar',
        (tester) async {
      await pump(tester);
      await primeraFranquicia(tester, respuesta: 'SÍ, CON TUTORIAL');
      await tester.tap(find.text('EMPEZAR').first);
      await esperar(tester, find.text('Elige tu equipo'));
      await tester.tap(find.text('ENTENDIDO'));
      await tester.pump(const Duration(milliseconds: 500));

      await elegirEquipo(tester, 'HEWKS');
      await esperar(tester, find.text('Tu alineación'));
      final db = abrirSlot(1);
      expect(await tester.runAsync(() => leerTutorial(db)),
          {PasoTutorial.elegirEquipo, PasoTutorial.alineacion});

      await tester.tap(find.text('DEJAR EL TUTORIAL'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(await tester.runAsync(() => leerTutorial(db)), isNull);
    });

    testWidgets('atrás desde la alineación deja elegir otro equipo, y al '
        'salir el menú responde', (tester) async {
      await pump(tester);
      await primeraFranquicia(tester);
      await tester.tap(find.text('EMPEZAR').first);

      await elegirEquipo(tester, 'HEWKS');
      final cierresAntes = almacen.cierres;
      await atras(tester);
      expect(almacen.cierres, cierresAntes,
          reason: 'la lista de equipos sigue usando la partida');
      await elegirEquipo(tester, 'CELTACS');
      final db = abrirSlot(1);
      expect(await tester.runAsync(() => leerEquipoFranquicia(db)), 'BOS');

      await atras(tester);
      await atras(tester);
      await esperar(tester, find.text('CONTINUAR'));
      expect(
          tester
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'CONTINUAR'))
              .onPressed,
          isNotNull);
    });

    testWidgets('atrás desde las ofertas de cantera no pierde la carrera',
        (tester) async {
      await pump(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'NUEVA PARTIDA'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'MODO JUGADOR'));
      await tester.pump();
      await tester.tap(find.text('EMPEZAR').first);
      await esperar(tester, find.text('CONFIRMAR IDENTIDAD'));
      await tester.enterText(find.byType(TextField).first, 'Prueba');
      await tester.pump();
      await tester.ensureVisible(find.text('CONFIRMAR IDENTIDAD'));
      await tester.pump();
      await tester.tap(find.text('CONFIRMAR IDENTIDAD'));
      await esperar(tester, find.textContaining('FICHAR POR'));

      expect(almacen.cierres, 0);
      await atras(tester);
      await esperar(tester, find.text('CONTINUAR'));

      // Y se retoma donde estaba.
      await tester.tap(find.text('CONTINUAR'));
      await esperar(tester, find.textContaining('FICHAR POR'));
    });
  });
}
