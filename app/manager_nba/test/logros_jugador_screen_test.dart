import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';
import 'package:manager_nba/features/modo_carrera/logros_jugador_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('los peldaños y la galería caben en un móvil de 390 px',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await guardarResumenJugadorGlobal(
        db,
        const ResumenJugadorGlobal(
          id: 'primera',
          apellido: 'Torres',
          posicion: 'PG',
          nacionalidad: 'ESP',
          edad: 38,
          puntos: 60000,
          ganancias: 1000000000,
          retirado: true,
          hallDeLaFama: true,
        ),
      );
      await guardarResumenJugadorGlobal(
        db,
        const ResumenJugadorGlobal(
          id: 'segunda', apellido: 'Cruz', posicion: 'C',
          nacionalidad: 'ESP', edad: 35, retirado: true,
        ),
      );
      await tester.pumpWidget(MaterialApp(
        home: LogrosJugadorScreen(db: db),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('60.000 / 100.000'), findsOneWidget);
    expect(find.text('250.000'), findsWidgets);
    expect(find.byType(LinearProgressIndicator), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Hazañas'));
    await tester.pumpAndSettle();
    expect(find.text('Robo del draft'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Hazañas'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Por carrera'));
    await tester.pumpAndSettle();
    expect(find.text('Elegir carrera'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Galería de leyendas'));
    await tester.tap(find.text('Galería de leyendas'));
    await tester.pumpAndSettle();
    expect(find.text('Torres'), findsOneWidget);
    expect(find.text('Hall of Fame'), findsOneWidget);
    expect(find.text('Cruz'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final salon = find.widgetWithText(Tab, 'Salón de la Fama');
    await tester.ensureVisible(salon);
    await tester.tap(salon);
    await tester.pumpAndSettle();
    expect(find.text('Torres'), findsOneWidget);
    expect(find.text('Cruz'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
