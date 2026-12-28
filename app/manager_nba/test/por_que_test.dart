import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:drift/native.dart';
import 'package:manager_nba/domain/boxscore_serializacion.dart';
import 'package:manager_nba/features/partido/alineacion_automatica.dart';
import 'package:manager_nba/features/partido/boxscore_screen.dart';
import 'package:manager_nba/features/partido/panel_por_que.dart';
import 'package:manager_nba/i18n/textos.dart';

import 'tipografia_de_prueba.dart';

/// DEN gana de 7 en casa a LAL. [puntos], vistos desde DEN.
sim.Boxscore _partido(Map<sim.FactorDePartido, double>? puntos) => sim.Boxscore(
      equipoLocal: 'DEN',
      equipoVisitante: 'LAL',
      marcadorLocal: 105,
      marcadorVisitante: 98,
      statsLocal: const [],
      statsVisitante: const [],
      parcialesLocal: const [26, 27, 25, 27],
      parcialesVisitante: const [24, 25, 24, 25],
      porQue: puntos == null ? null : sim.PorQue(puntos),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarTipografiaDelJuego);

  final es = textosDe(Idioma.espanol);
  const puntos = {
    sim.FactorDePartido.aciertoPropio: 9.0,
    sim.FactorDePartido.cansancio: -3.0,
    sim.FactorDePartido.campo: 1.0,
    sim.FactorDePartido.estilo: 0.2,
  };

  Future<void> abrir(WidgetTester tester, Widget w,
      [Idioma idioma = Idioma.espanol]) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Idiomas(
      textos: textosDe(idioma),
      child: MaterialApp(home: Scaffold(body: ListView(children: [w]))),
    ));
    await tester.pump();
  }

  testWidgets('se cuenta desde tu lado, ganes o pierdas', (tester) async {
    await abrir(tester, PanelPorQue(equipo: 'DEN', partidos: [_partido(puntos)]));
    expect(find.text(es.porQueHasGanado.toUpperCase()), findsOneWidget);
    expect(find.text('+9'), findsOneWidget);
    expect(find.text('−3'), findsOneWidget);
    // Lo que no llega a medio punto no dice nada.
    expect(find.text(es.factorDePartido(sim.FactorDePartido.estilo)),
        findsNothing);
    expect(find.text(es.consejoDePartido(sim.FactorDePartido.cansancio)),
        findsOneWidget);

    // El rival, el mismo partido: su cansancio era su ventaja.
    await abrir(tester, PanelPorQue(equipo: 'LAL', partidos: [_partido(puntos)]));
    expect(find.text(es.porQueHasPerdido.toUpperCase()), findsOneWidget);
    expect(find.text('−9'), findsOneWidget);
    expect(find.text('+3'), findsOneWidget);
    expect(find.byIcon(Icons.lightbulb_outline), findsNothing);
  });

  testWidgets('con varios partidos, la media', (tester) async {
    await abrir(
        tester,
        PanelPorQue(equipo: 'DEN', partidos: [
          _partido({sim.FactorDePartido.cansancio: -3}),
          _partido({sim.FactorDePartido.cansancio: -2}),
          _partido(null), // guardado antes de que existiera: no cuenta
        ]));
    expect(find.text('−2,5'), findsOneWidget);
    expect(find.text(es.queHaPesado.toUpperCase()), findsOneWidget);
  });

  testWidgets('sin tu equipo o sin datos no sale nada', (tester) async {
    for (final (equipo, p) in [('BOS', _partido(puntos)), ('DEN', _partido(null))]) {
      await tester.pumpWidget(MaterialApp(
          home: BoxscoreScreen(boxscore: p, equipoUsuario: equipo)));
      await tester.pump();
      expect(find.text(es.porQueHasGanado.toUpperCase()), findsNothing);
      expect(find.text(es.puntosDeCadaCosa), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  for (final idioma in Idioma.values) {
    testWidgets('cabe en $idioma y siempre hay consejo', (tester) async {
      for (final f in sim.FactorDePartido.values) {
        expect(textosDe(idioma).consejoDePartido(f).isNotEmpty, f.seTrabaja);
        await abrir(
            tester,
            PanelPorQue(equipo: 'DEN', partidos: [
              _partido({f: -12, sim.FactorDePartido.campo: -10})
            ]),
            idioma);
        expect(tester.takeException(), isNull);
      }
    });
  }

  test('un lesionado de los buenos cuenta como baja y sobrevive al guardado',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await importarJugadoresSiHaceFalta(db);
    Future<List<Jugador>> de(String equipo) => (db.select(db.jugadores)
          ..where((t) => t.equipo.equals(equipo)))
        .get();
    final den = (await de('DEN'))..sort((a, b) => b.media.compareTo(a.media));
    final b = sim.simularPartido(
      local: generarAlineacionAutomatica('DEN', den,
          lesionadosIds: {den.first.id}),
      visitante: generarAlineacionAutomatica('LAL', await de('LAL')),
      seed: 4,
    );
    expect(b.porQue![sim.FactorDePartido.bajas], lessThan(-1));
    expect(boxscoreDesdeJson(boxscoreAJson(b)).porQue!.puntos,
        b.porQue!.puntos);
  });
}
