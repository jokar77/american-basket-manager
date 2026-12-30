import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/patrimonio_jugador_repository.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';
import 'package:manager_nba/features/modo_carrera/museo_jugador_panel.dart';
import 'package:material_ui/material_ui.dart';

const jugador = ResumenJugadorGlobal(
  id: 'museo', apellido: 'Torres', posicion: 'PG', nacionalidad: 'ESP',
  edad: 38, dorsal: 7, retirado: true, puntos: 35000, anillos: 1,
  ganancias: 3500000000, hallDeLaFama: true,
  vitrinaTemporadas: [
    TemporadaMuseoJugador(numero: 5, equipo: 'BOS', puntos: 2000,
        asistencias: 700, rebotes: 400, partidos: 82, anillo: true),
  ],
  vitrinaMedallas: [MedallaMuseoJugador('mundial', 'oro', 2030)],
);

void main() {
  test('el JSON conserva las piezas y acepta fotos de una versión anterior', () {
    final copia = ResumenJugadorGlobal.fromJson(jugador.toJson());
    expect(copia.dorsal, 7);
    expect(copia.vitrinaTemporadas.single.equipo, 'BOS');
    expect(copia.vitrinaTemporadas.single.anillo, isTrue);
    expect(copia.vitrinaMedallas.single.anio, 2030);
    final antiguo = jugador.toJson()
      ..remove('dorsal')..remove('vitrinaTemporadas')..remove('vitrinaMedallas');
    final previa = ResumenJugadorGlobal.fromJson(antiguo);
    expect(previa.anillos, 1);
    expect(previa.vitrinaTemporadas, isEmpty);
    expect(previa.dorsal, isNull);
  });

  testWidgets('la sala comprada muestra una pieza auténtica a 390 px', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await guardarResumenJugadorGlobal(db, jugador);
      await ampliarSalaMuseoJugador(db, SalaMuseoJugador.campeones, 1);
      await tester.pumpWidget(MaterialApp(home: Scaffold(
        body: MuseoJugadorPanel(db: db, registro: RegistroJugadores([jugador])),
      )));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('Sala de campeones'), findsOneWidget);
    await tester.tap(find.text('Sala de campeones'));
    await tester.pumpAndSettle();
    expect(find.text('Torres'), findsOneWidget);
    expect(find.textContaining('BOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
