import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/domain/clasificacion_leyendas_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/features/modo_carrera/comparar_leyendas_jugador_screen.dart';
import 'package:material_ui/material_ui.dart';

const a = ResumenJugadorGlobal(id: 'a', apellido: 'Torres', posicion: 'PG',
    nacionalidad: 'ESP', edad: 40, retirado: true,
    puntos: 20000, asistencias: 10000, anillos: 1, partidos: 1000,
    ganancias: 600000000, gastosPersonales: 100000000);
const b = ResumenJugadorGlobal(id: 'b', apellido: 'Vega', posicion: 'C',
    nacionalidad: 'ESP', edad: 37, retirado: true,
    puntos: 18000, rebotes: 12000, anillos: 5, partidos: 600,
    ganancias: 550000000);
const c = ResumenJugadorGlobal(id: 'c', apellido: 'Soto', posicion: 'SF',
    nacionalidad: 'ESP', edad: 36, retirado: true, puntos: 20000);
const activa = ResumenJugadorGlobal(id: 'd', apellido: 'Luna', posicion: 'SG',
    nacionalidad: 'ESP', edad: 30, puntos: 50000);

void main() {
  test('orden por categoría, empates y carreras activas excluidas', () {
    final puntos = clasificarLeyendasJugador([b, activa, c, a], MetricaLeyendaJugador.puntos);
    expect(puntos.map((f) => f.jugador.id), ['a','c','b']);
    expect(puntos.map((f) => f.puesto), [1,1,3]);
    final anillos = clasificarLeyendasJugador([a,b,c], MetricaLeyendaJugador.anillos);
    expect(anillos.first.jugador.id, 'b');
    final medias = clasificarLeyendasJugador([a,b,c], MetricaLeyendaJugador.puntosPorPartido);
    expect(medias.first.jugador.id, 'b');
    expect(medias.last.valor, isNull);
    expect(medias.last.puesto, isNull);
  });

  test('comparación sin inventar medias ni mezclar ingresos y patrimonio', () {
    expect(compararMetricaLeyenda(a,b,MetricaLeyendaJugador.puntos), VentajaLeyenda.izquierda);
    expect(compararMetricaLeyenda(a,b,MetricaLeyendaJugador.anillos), VentajaLeyenda.derecha);
    expect(compararMetricaLeyenda(a,b,MetricaLeyendaJugador.patrimonioNeto), VentajaLeyenda.derecha);
    expect(compararMetricaLeyenda(a,c,MetricaLeyendaJugador.puntos), VentajaLeyenda.empate);
    expect(compararMetricaLeyenda(a,c,MetricaLeyendaJugador.puntosPorPartido), VentajaLeyenda.sinDatos);
  });

  testWidgets('comparación de dos leyendas a 390 px con selector', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: CompararLeyendasJugadorScreen(leyendas: [a,b,c]),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Torres'), findsOneWidget);
    expect(find.text('Vega'), findsOneWidget);
    expect(find.text('20.000'), findsWidgets);
    expect(find.text('18.000'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Soto').last);
    await tester.pumpAndSettle();
    expect(find.text('Soto'), findsOneWidget);
    expect(find.text('Vega'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
