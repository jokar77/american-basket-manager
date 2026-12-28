import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/estilo_repository.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/resumen_temporada_repository.dart';
import 'package:manager_nba/domain/tarjeta_temporada_repository.dart';
import 'package:manager_nba/domain/tipo_premio.dart';
import 'package:manager_nba/domain/tutorial_repository.dart';
import 'package:manager_nba/features/roster/estilo_sheet.dart';
import 'package:manager_nba/features/temporada/tarjeta_temporada_screen.dart';
import 'package:manager_nba/i18n/textos.dart';

import 'tipografia_de_prueba.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('en la partida', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      await importarJugadoresSiHaceFalta(db);
      await crearFranquicia(db, 'CLE');
    });
    tearDown(() => db.close());

    test('el estilo elegido llega al partido, y sin elegir decide el '
        'entrenador', () async {
      final plantilla = await (db.select(db.jugadores)
            ..where((t) => t.equipo.equals('CLE')))
          .get();
      await guardarRotacion(db, generarRotacionAutomatica(plantilla));
      Future<sim.EquipoPartido> equipo() =>
          construirEquipoUsuarioParaFecha(db, 'CLE', DateTime(2025, 11));

      final auto = await equipo();
      expect(await leerEstilo(db), isNull);
      expect(
          auto.estilo, sim.EstiloDeJuego.recomendadoPara(auto.jugadores));

      const elegido = sim.EstiloDeJuego(
        mentalidad: sim.Mentalidad.defensiva,
        ataque: sim.EstiloDeAtaque.triples,
        defensa: sim.EstiloDeDefensa.interior,
        ritmo: sim.Ritmo.lento,
      );
      await guardarEstilo(db, elegido);
      expect((await equipo()).estilo, elegido);

      await guardarEstilo(db, null);
      expect((await equipo()).estilo, auto.estilo);
    });

    test('un estilo que ya no existe no rompe la partida', () {
      expect(estiloDesdeTexto('zona,triples'),
          const sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.triples));
    });

    test('cada consejo sale una vez, y solo con tutorial', () async {
      expect(await estrenarConsejo(db, PasoTutorial.menu), isFalse);

      await empezarTutorial(db);
      expect(await estrenarConsejo(db, PasoTutorial.menu), isTrue);
      expect(await estrenarConsejo(db, PasoTutorial.menu), isFalse);
      expect(await estrenarConsejo(db, PasoTutorial.elegirEquipo), isFalse);
      expect(await estrenarConsejo(db, PasoTutorial.pretemporada), isTrue);
      expect(await leerTutorial(db), isNull, reason: 'era el último');
    });

    test('la tarjeta recoge récord, copa, premios y playoffs', () async {
      final jugador = await (db.select(db.jugadores)
            ..where((t) => t.equipo.equals('CLE'))
            ..limit(1))
          .getSingle();
      await db.into(db.estadisticasTemporadaJugador).insertOnConflictUpdate(
          EstadisticasTemporadaJugadorCompanion.insert(
              jugadorId: Value(jugador.id),
              partidosJugados: const Value(10),
              puntosTotales: const Value(250)));
      await db.into(db.premiosTemporada).insert(
          PremiosTemporadaCompanion.insert(
              tipo: TipoPremio.mvp.name, jugadorId: jugador.id));

      final tarjeta = await leerTarjetaDeTemporada(db, 'CLE');
      expect(tarjeta.maximoAnotador!.jugadorId, jugador.id);
      expect(tarjeta.premios.single.jugador, jugador.nombreFicticio);
      expect(tarjeta.playoffs, ResultadoEnPlayoffs.pendiente);
      expect(tarjeta.ganasteLaCopa, isFalse);
    });
  });

  test('hasta dónde llegaste en los playoffs', () {
    var id = 0;
    Serie serie(String etapa, String rival, String? ganador) => Serie(
          id: id++,
          conferencia: 'Este',
          ronda: 1,
          etapa: etapa,
          equipoA: 'CLE',
          equipoB: rival,
          seedA: 1,
          seedB: 2,
          victoriasA: 0,
          victoriasB: 0,
          victoriasNecesarias: 4,
          ganador: ganador,
        );
    final primera = serie('ronda1_2v7', 'BOS', 'CLE');
    final semis = serie('semis_a', 'NYK', 'CLE');
    final conf = serie('finalConferencia', 'DET', 'CLE');
    ResultadoEnPlayoffs de(List<Serie> s) => resultadoEnPlayoffs(s, 'CLE');

    expect(resultadoEnPlayoffs([primera], 'LAL'), ResultadoEnPlayoffs.fuera);
    expect(de([serie('playin_7v8', 'BOS', 'BOS')]),
        ResultadoEnPlayoffs.playIn);
    expect(de([serie('ronda1_2v7', 'BOS', 'BOS')]),
        ResultadoEnPlayoffs.primeraRonda);
    expect(de([primera, serie('semis_a', 'NYK', 'NYK')]),
        ResultadoEnPlayoffs.semifinales);
    expect(de([primera, semis, serie('finalConferencia', 'DET', null)]),
        ResultadoEnPlayoffs.pendiente);
    expect(de([primera, semis, conf, serie('finalNBA', 'OKC', 'OKC')]),
        ResultadoEnPlayoffs.finalista);
    expect(de([primera, semis, conf, serie('finalNBA', 'OKC', 'CLE')]),
        ResultadoEnPlayoffs.campeon);
  });

  group('en pantalla', () {
    setUpAll(cargarTipografiaDelJuego);

    void movil(WidgetTester tester) {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('la hoja de estilo cabe en un móvil y guarda al tocar',
        (tester) async {
      movil(tester);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      sim.EstiloDeJuego? elegido;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => elegirEstilo(context,
                db: db,
                estilo: null,
                jugadores: const [],
                onCambio: (e) => elegido = e),
            child: const Text('abrir'),
          ),
        ),
      ));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Triples'));
      await tester.pumpAndSettle();
      expect(elegido,
          const sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.triples));
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(elegido, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la tarjeta más cargada no se desborda en ningún idioma',
        (tester) async {
      movil(tester);
      const resumen = ResumenDeTemporada(
        etiquetaTemporada: '2025-26',
        numeroTemporada: 1,
        victorias: 64,
        derrotas: 18,
        conferencia: 'Oeste',
        puestoEnConferencia: 1,
        puestoEnLaLiga: 1,
        puntosFavorPorPartido: 118,
        puntosContraPorPartido: 109,
        mejorRachaGanando: 9,
        peorRachaPerdiendo: 2,
        mejorVictoria: null,
        peorDerrota: null,
        partidos: [],
        jugadores: [],
        clasificacion: [],
      );
      const nombre = 'Shaki Gilgeuus-Alexander Larguísimo';
      const datos = TarjetaDeTemporada(
        resumen: resumen,
        playoffs: ResultadoEnPlayoffs.campeon,
        ganasteLaCopa: true,
        maximoAnotador: JugadorDelResumen(
            jugadorId: 1,
            nombre: nombre,
            posicion: 'PG',
            media: 97,
            partidosJugados: 80,
            puntos: 32.4,
            asistencias: 6,
            rebotes: 5),
        premios: [
          (premio: TipoPremio.mvp, jugador: nombre),
          (premio: TipoPremio.mejorDefensor, jugador: nombre),
          (premio: TipoPremio.rookieDelAno, jugador: nombre),
          (premio: TipoPremio.masMejorado, jugador: nombre),
        ],
      );
      for (final idioma in Idioma.values) {
        await tester.pumpWidget(MaterialApp(
          home: Idiomas(
            textos: textosDe(idioma),
            child: const Material(
              child: FittedBox(
                child: TarjetaDeTemporadaVista(datos: datos, equipo: 'POR'),
              ),
            ),
          ),
        ));
        expect(tester.takeException(), isNull, reason: idioma.nombre);
      }
    });
  });
}
