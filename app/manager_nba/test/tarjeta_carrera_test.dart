import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:manager_nba/domain/carrera_repository.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/domain/retiro_repository.dart';
import 'package:manager_nba/domain/tipo_premio.dart';
import 'package:manager_nba/features/modo_carrera/tarjeta_carrera_screen.dart';
import 'package:manager_nba/i18n/textos.dart';

import 'tipografia_de_prueba.dart';

void main() {
  setUpAll(cargarTipografiaDelJuego);

  EtapaEnEquipo etapa(String equipo, int desde, int hasta, int partidos) =>
      EtapaEnEquipo(
        equipo: equipo,
        desdeTemporada: desde,
        hastaTemporada: hasta,
        partidos: partidos,
        puntos: 0,
        asistencias: 0,
        rebotes: 0,
      );

  final datos = DatosDeRetiro(
    estado: const EstadoCarrera(
      apellido: 'Fernández de la Vega Larguísimo',
      dorsal: 77,
      posicion: 'PG',
      nacionalidad: 'ESP',
      edad: 38,
      fase: FaseCarrera.retirado,
      organizacionActual: null,
      media: 71,
      potencial: 71,
      equipoNba: null,
      jugadorId: 1,
      temporadaNba: 18,
      cadenciaAnios: 1,
      mejorMedia: 96,
    ),
    carrera: CarreraJugador(
      jugadorId: 1,
      nombre: 'x',
      nombreReal: 'x',
      posicion: 'PG',
      // En Portland estuvo dos veces: entre las dos, más que en Boston.
      etapas: [
        etapa('POR', 1, 5, 350),
        etapa('BOS', 6, 12, 480),
        etapa('POR', 13, 18, 370),
      ],
      partidos: 1200,
      puntos: 32400,
      asistencias: 9600,
      rebotes: 7200,
      mejorMedia: 96,
      temporadasPrevias: 0,
      prestigioPrevio: 0,
      ptsPgReferencia: 0,
      astPgReferencia: 0,
      trbPgReferencia: 0,
      premios: {for (final p in TipoPremio.values) p: 12},
      anillos: const [3, 4, 9],
      copas: const [],
    ),
    enHallDeLaFama: true,
    camisetasRetiradas: const [],
    extras: const ExtrasDeCarrera(gananciasTotales: 0, torneos: []),
    puestos: (puntos: null, asistencias: null, rebotes: null),
  );

  test('la tarjeta lleva el equipo en el que más jugó, sumando sus etapas',
      () => expect(datos.equipoDeSuVida, 'POR'));

  test('el mensaje reta en todos los idiomas y lleva la mejor media', () {
    for (final idioma in Idioma.values) {
      final textos = textosDe(idioma);
      final mensaje = textos.compartirCarreraTexto('Testigo', 96, 18, '27.0');
      expect(mensaje, endsWith(textos.puedesSuperarme));
      for (final dato in ['Testigo', '96', '18', '27.0']) {
        expect(mensaje, contains(dato), reason: idioma.nombre);
      }
    }
  });

  testWidgets('la tarjeta más cargada cabe en un móvil en todos los idiomas',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final idioma in Idioma.values) {
      await tester.pumpWidget(MaterialApp(
        home: Idiomas(
          textos: textosDe(idioma),
          child: TarjetaCarreraScreen(datos: datos),
        ),
      ));
      expect(tester.takeException(), isNull, reason: idioma.nombre);
      expect(find.text(textosDe(idioma).nombreDeVeredicto(datos.veredicto)),
          findsOneWidget);
    }
  });
}
