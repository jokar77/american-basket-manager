import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/draft_repository.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/momentos_de_playoffs.dart';
import 'package:manager_nba/domain/tipo_premio.dart';
import 'package:manager_nba/features/temporada/draft_screen.dart';
import 'package:manager_nba/i18n/textos.dart';
import 'package:manager_nba/shared/confirmar_traspaso.dart';
import 'package:manager_nba/shared/estilo.dart';
import 'package:manager_nba/shared/icono_de_premio.dart';
import 'package:manager_nba/shared/momento_dialog.dart';

import 'tipografia_de_prueba.dart';

Serie _serie(int id, String etapa, int ronda,
        {String? ganador, String rival = 'OKC'}) =>
    Serie(
      id: id,
      conferencia: etapa == 'finalNBA' ? 'Final' : 'Oeste',
      ronda: ronda,
      etapa: etapa,
      equipoA: 'DEN',
      equipoB: rival,
      seedA: 1,
      seedB: 8,
      victoriasA: ganador == 'DEN' ? 4 : 2,
      victoriasB: ganador == 'DEN' ? 2 : 4,
      victoriasNecesarias: 4,
      ganador: ganador,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarTipografiaDelJuego);

  MomentoDePlayoffs? momento(List<Serie> antes, List<Serie> despues) =>
      momentoDePlayoffs(antes, despues, 'DEN')?.momento;

  test('perder el 7-8 da otra oportunidad; perder la siguiente, no', () {
    final sin = _serie(1, 'playin_7v8', 0);
    final perdida = _serie(1, 'playin_7v8', 0, ganador: 'OKC');
    expect(momento([sin], [sin]), isNull);
    expect(momento([sin], [perdida]), MomentoDePlayoffs.otraOportunidad);
    expect(
        momento([
          perdida
        ], [
          perdida,
          _serie(2, 'playin_final', 0, ganador: 'OKC'),
        ]),
        MomentoDePlayoffs.caeEnPlayIn);
  });

  test('simulando de un tirón se cuenta solo dónde has acabado', () {
    expect(
        momento([], [
          _serie(2, 'semis_a', 2, ganador: 'OKC'),
          _serie(1, 'ronda1_1v8', 1, ganador: 'DEN'),
          _serie(3, 'finalConferencia', 3, ganador: 'OKC').copyWith(
              equipoA: 'HOU'),
        ]),
        MomentoDePlayoffs.caeEnSemifinales);
  });

  test('el anillo no sale aquí: tiene su propia celebración', () {
    expect(momento([], [_serie(1, 'finalNBA', 4, ganador: 'DEN')]), isNull);
    expect(momento([], [_serie(1, 'finalNBA', 4, ganador: 'OKC')]),
        MomentoDePlayoffs.pierdeLaFinal);
  });

  Future<BuildContext> abrir(WidgetTester tester, Idioma idioma) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext contexto;
    await tester.pumpWidget(Idiomas(
      textos: textosDe(idioma),
      child: MaterialApp(home: Builder(builder: (context) {
        contexto = context;
        return const Scaffold();
      })),
    ));
    return contexto;
  }

  for (final idioma in Idioma.values) {
    testWidgets('todos los momentos caben en $idioma', (tester) async {
      final contexto = await abrir(tester, idioma);
      for (final m in MomentoDePlayoffs.values) {
        final textos = textosDe(idioma).momento(m);
        mostrarMomento(contexto,
            equipo: 'DEN',
            titulo: textos.titulo,
            texto: textos.texto,
            bueno: m.bueno);
        await tester.pumpAndSettle();
        expect(find.text(textos.texto), findsOneWidget);
        await tester.tap(find.byType(BotonDialogoPrincipal));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('cada premio tiene su dibujo', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Wrap(children: [
        for (final p in TipoPremio.values) IconoDePremio(premio: p),
      ]),
    ));
    expect(tester.takeException(), isNull);
  });

  group('con la liga', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await importarJugadoresSiHaceFalta(db);
      await crearFranquicia(db, 'DEN');
    });
    tearDown(() => db.close());

    testWidgets('cerrar un traspaso se pregunta siempre', (tester) async {
      final contexto = await abrir(tester, Idioma.espanol);
      final plantilla = (await tester.runAsync(() => (db.select(db.jugadores)
            ..where((t) => t.equipo.equals('DEN')))
          .get()))!;
      bool? cerrado;
      confirmarTraspaso(contexto,
              recibes: plantilla.take(3).toList(),
              entregas: plantilla.skip(3).take(3).toList(),
              aviso: 'ojo')
          .then((v) => cerrado = v);
      await tester.pumpAndSettle();
      for (final j in plantilla.take(6)) {
        expect(find.text(j.nombreFicticio), findsOneWidget);
      }
      expect(find.text('ojo'), findsOneWidget);
      await tester.tap(find.byType(BotonDialogoSecundario));
      await tester.pumpAndSettle();
      expect(cerrado, isFalse);
    });

    testWidgets('en el draft, un toque no gasta la elección', (tester) async {
      await tester.runAsync(() => iniciarDraft(db,
          anioDraft: 2026, ordenDeEleccion: const ['DEN', 'BOS']));
      await abrir(tester, Idioma.espanol);
      await tester.pumpWidget(Idiomas(
        textos: textosDe(Idioma.espanol),
        child: MaterialApp(home: DraftScreen(db: db, equipoUsuario: 'DEN')),
      ));
      Future<void> esperar(bool Function() listo) async {
        for (var i = 0; i < 100 && !listo(); i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<int> hechas() async => (await tester
              .runAsync(() => db.select(db.jugadoresDrafteados).get()))!
          .length;
      final flecha = find.byIcon(Icons.chevron_right);
      await esperar(() => flecha.evaluate().isNotEmpty);

      await tester.tap(flecha.first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BotonDialogoSecundario));
      await tester.pumpAndSettle();
      expect(await hechas(), 0);

      await tester.tap(flecha.first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BotonDialogoPrincipal));
      await esperar(() => find.text('CONTINUAR').evaluate().isNotEmpty);
      expect(await hechas(), 1);
      expect(find.textContaining('elige a'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
