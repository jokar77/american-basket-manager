import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/bandeja_entrenador.dart';
import 'package:manager_nba/domain/bandeja_entrenador_repository.dart';
import 'package:manager_nba/domain/entrenador_usuario_repository.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:manager_nba/domain/partida_entrenador.dart';
import 'package:manager_nba/domain/tipo_evento_temporada.dart';
import 'package:manager_nba/features/modo_entrenador/bandeja_entrenador_screen.dart';
import 'package:manager_nba/features/calendario/simulacion_ui.dart';
import 'package:manager_nba/i18n/textos.dart';
import 'package:manager_nba/shared/estilo.dart';

import 'tipografia_de_prueba.dart';

EstadoEntrenadorUsuario _estado() => EstadoEntrenadorUsuario(
  entrenadorId: 1, nombre: 'Prueba', inicio: InicioEntrenador.libre,
  equipo: 'DET', habilidades: HabilidadesEntrenador(),
);

Future<void> _preparar(AppDatabase db) async {
  await db.into(db.temporada).insert(TemporadaCompanion.insert(anioInicio: 2026));
  await guardarEntrenadorUsuario(db, _estado());
  await db.into(db.eventosTemporada).insert(EventosTemporadaCompanion.insert(
    fecha: DateTime(2027, 2, 15), tipo: TipoEventoTemporada.fechaLimiteTraspasos.name,
  ));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarTipografiaDelJuego);

  test('las carreras anteriores no pierden datos y empiezan con una bandeja vacía', () {
    final json = _estado().aJson()..remove('bandeja');
    final estado = EstadoEntrenadorUsuario.desdeJson(json);
    expect(estado.bandeja.mensajes, isEmpty);
    expect(estado.bandeja.pausarMercado, isTrue);
    expect(estado.bandeja.relacionDe(1).factorRendimiento, 1.0);
    expect(estado.equipo, 'DET');
  });

  test('los avisos llegan antes del plazo y no se duplican al volver a simular', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _preparar(db);
    final primero = await prepararMensajesDirectiva(db, DateTime(2027, 1, 25), DateTime(2027, 2, 1));
    expect(primero.map((m) => m.tipo), [TipoMensajeTecnico.bienvenida]);
    final segundo = await prepararMensajesDirectiva(db, DateTime(2027, 2, 1), DateTime(2027, 2, 8));
    expect(segundo.single.tipo, TipoMensajeTecnico.traspasos);
    expect(segundo.single.fecha.isBefore(DateTime(2027, 2, 15)), isTrue);
    expect(segundo.single.fecha, DateTime(2027, 2, 1));
    expect(await prepararMensajesDirectiva(db, DateTime(2027, 2, 1), DateTime(2027, 2, 8)), isEmpty);
    await responderMensajeTecnico(db, segundo.single.id, 0);
    await responderMensajeTecnico(db, segundo.single.id, 1);
    await guardarPausasTecnico(db, mercado: false);
    final b = (await leerEntrenadorUsuario(db))!.bandeja;
    expect(b.mensajes.first.respuesta, 0);
    expect(b.mensajes.first.leido, isTrue);
    expect(b.sinLeer, 1);
    expect(b.pausarMercado, isFalse);
    expect(BandejaEntrenador.desdeJson(b.aJson()).aJson(), b.aJson());
  });

  test('los minutos afectan al ánimo, las estrellas tienen más peso y el efecto está acotado', () {
    const previa = RelacionTecnica();
    final estrella = revisarRelacion(previa: previa, minutos: 8, esperados: 32,
      buenosResultados: false, estrella: true, liderazgo: 0);
    final suplente = revisarRelacion(previa: previa, minutos: 8, esperados: 14,
      buenosResultados: false, estrella: false, liderazgo: 0);
    expect(estrella.satisfaccion, lessThan(suplente.satisfaccion));
    expect(estrella.relacion, lessThan(suplente.relacion));
    expect(estrella.factorRendimiento, lessThan(1.0));
    expect(const RelacionTecnica(satisfaccion: 0, relacion: 0).factorRendimiento,
      greaterThanOrEqualTo(0.96));
    expect(const RelacionTecnica(satisfaccion: 100, relacion: 100).factorRendimiento,
      lessThanOrEqualTo(1.025));
    expect(responderVestuario(estrella, TipoMensajeTecnico.pelea, 0, segundo: true).relacion,
      greaterThan(responderVestuario(estrella, TipoMensajeTecnico.pelea, 1, segundo: true).relacion));
  });

  test('las peleas requieren dos avisos previos y mal ambiente persistente', () {
    const mal = RelacionTecnica(satisfaccion: 30, relacion: 42);
    final relaciones = {1: mal, 2: mal};
    final historial = <MensajeTecnico>[];
    TipoMensajeTecnico? elegir({bool buenos = false}) =>
        elegirIncidenteVestuario(
          relaciones: relaciones, disponibles: [2, 1], estrellas: {1},
          historial: historial, buenosResultados: buenos,
        )?.tipo;
    MensajeTecnico aviso(int id, TipoMensajeTecnico tipo) => MensajeTecnico(
        id: '$id', tipo: tipo, equipo: 'DET', temporada: 1,
        fecha: DateTime(2027, 1, id), jugadores: [id]);

    expect(elegir(), TipoMensajeTecnico.critica);
    historial.add(aviso(1, TipoMensajeTecnico.critica));
    expect(elegir(), TipoMensajeTecnico.minutos);
    historial.add(aviso(2, TipoMensajeTecnico.minutos));
    expect(elegir(buenos: true), isNull);
    relaciones[2] = const RelacionTecnica(satisfaccion: 40, relacion: 55);
    expect(elegir(), isNull);
    relaciones[2] = mal;
    expect(elegir(), TipoMensajeTecnico.pelea);

    historial.add(MensajeTecnico(
      id: 'pelea', tipo: TipoMensajeTecnico.pelea, equipo: 'DET',
      temporada: 1, fecha: DateTime(2027, 2, 1), jugadores: [1, 2],
    ));
    expect(elegir(), isNull);
  });

  test('una queja superada se conserva pero no se puede contestar después',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await _preparar(db);
    final temporada = await db.select(db.temporada).getSingle();
    final aviso = MensajeTecnico(
      id: 'queja', tipo: TipoMensajeTecnico.minutos, equipo: 'DET',
      temporada: temporada.numero, fecha: DateTime(2027, 1, 1),
      jugadores: [1],
    );
    final pelea = MensajeTecnico(
      id: 'pelea', tipo: TipoMensajeTecnico.pelea, equipo: 'DET',
      temporada: temporada.numero, fecha: DateTime(2027, 2, 1),
      jugadores: [1, 2],
    );
    final b = BandejaEntrenador(mensajes: [pelea, aviso]);
    expect(b.avisoSuperado(aviso), isTrue);
    expect(b.avisoSuperado(pelea), isFalse);
    expect(BandejaEntrenador(mensajes: [aviso]).avisoSuperado(aviso), isFalse);
    await guardarEntrenadorUsuario(db, _estado().copyWith(bandeja: b));
    await responderMensajeTecnico(db, aviso.id, 0);
    final guardado = (await leerEntrenadorUsuario(db))!.bandeja;
    expect(guardado.mensajes.last.respuesta, isNull);
    expect(guardado.avisoSuperado(guardado.mensajes.last), isTrue);
    await responderMensajeTecnico(db, pelea.id, 0);
    expect((await leerEntrenadorUsuario(db))!.bandeja.mensajes.first.respuesta, 0);
  });

  test('una salida exige crisis prolongada, es excepcional y reversible', () {
    final historial = [
      MensajeTecnico(id: 'aviso', tipo: TipoMensajeTecnico.critica,
          equipo: 'DET', temporada: 1, fecha: DateTime(2027, 1, 1),
          jugadores: [1]),
      MensajeTecnico(id: 'pelea', tipo: TipoMensajeTecnico.pelea,
          equipo: 'DET', temporada: 1, fecha: DateTime(2027, 2, 1),
          jugadores: [1, 2]),
    ];
    final relaciones = {
      1: const RelacionTecnica(satisfaccion: 16, relacion: 28),
    };
    TipoMensajeTecnico? elegir(int anios, {int jugados = 56, bool buenos = false}) =>
        elegirSalidaVestuario(relaciones: relaciones, contratos: {1: anios},
            historial: historial, jugados: jugados, buenosResultados: buenos)?.tipo;
    expect(elegir(2, jugados: 40), isNull);
    expect(elegir(2, buenos: true), isNull);
    expect(elegir(2), TipoMensajeTecnico.pideTraspaso);
    expect(elegir(1), TipoMensajeTecnico.noRenueva);
    final negativa = MensajeTecnico(id: 'no', tipo: TipoMensajeTecnico.noRenueva,
        equipo: 'DET', temporada: 1, fecha: DateTime(2027, 3, 1),
        jugadores: [1]);
    final b = BandejaEntrenador(mensajes: [negativa, ...historial],
        relaciones: relaciones, equipoRevision: 'DET', temporadaRevision: 1);
    expect(b.rechazaRenovar(1, 'DET', 1), isTrue);
    expect(b.rechazaRenovar(1, 'DET', 2), isFalse);
    expect(b.rechazaRenovar(1, 'BOS', 1), isFalse);
    expect(b.copiar(relaciones: {1: const RelacionTecnica()})
        .rechazaRenovar(1, 'DET', 1), isFalse);
    expect(BandejaEntrenador.desdeJson(b.aJson()).rechazaRenovar(1, 'DET', 1),
        isTrue);
    historial.add(negativa);
    expect(elegir(1), isNull);
  });

  testWidgets('el aviso de mercado devuelve el control antes del partido',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _preparar(db);
      await db.into(db.partidosCalendario).insert(
        PartidosCalendarioCompanion.insert(
          equipoPropietario: 'DET', rival: 'BOS',
          fecha: DateTime(2027, 2, 1), esLocal: true,
        ),
      );
    });

    late BuildContext contexto;
    final textos = textosDe(Idioma.espanol);
    await tester.pumpWidget(MaterialApp(
      theme: temaDeApp(Brightness.dark),
      home: Idiomas(textos: textos, child: Builder(builder: (context) {
        contexto = context;
        return const SizedBox();
      })),
    ));
    late Future<ResultadoLoteSimulado> simulacion;
    final aviso = find.byType(AlertDialog);
    await tester.runAsync(() async {
      simulacion = simularHastaConDialogo(
          contexto, db, 'DET', DateTime(2027, 2, 8));
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        if (aviso.evaluate().isNotEmpty) return;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    expect(aviso, findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text(textos.masTarde.toUpperCase()));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final resultado = await simulacion.timeout(const Duration(seconds: 5));
      expect(resultado.partidos, isEmpty);
      expect((await db.select(db.partidosCalendario).getSingle()).jugado, isFalse);
      final b = (await leerEntrenadorUsuario(db))!.bandeja;
      final m = b.mensajes.singleWhere((m) =>
          m.tipo == TipoMensajeTecnico.traspasos);
      expect(m.fecha, DateTime(2027, 2, 1));
      expect(await prepararMensajesDirectiva(
          db, DateTime(2027, 2, 1), DateTime(2027, 2, 8)), isEmpty);
    });
  });

  testWidgets('bandeja a 390 px en los siete idiomas', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _preparar(db);
      await prepararMensajesDirectiva(db, DateTime(2027, 2, 1), DateTime(2027, 2, 8));
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final idioma in Idioma.values) {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(idioma),
        theme: temaDeApp(Brightness.dark),
        home: Idiomas(textos: textosDe(idioma), child: BandejaEntrenadorScreen(db: db)),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(textosDe(idioma).pedirRefuerzoTecnico), findsOneWidget);
      expect(tester.takeException(), isNull, reason: idioma.nombre);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
