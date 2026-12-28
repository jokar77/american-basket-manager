import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:manager_nba/domain/equipos_info.dart';
import 'package:manager_nba/i18n/textos.dart';
import 'package:manager_nba/shared/contraste.dart';
import 'package:manager_nba/shared/estilo.dart';

import 'tipografia_de_prueba.dart';

/// Que lo que hay en pantalla se pueda leer: colores de club sobre el fondo
/// de la app y botones estrechos de móvil.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(cargarTipografiaDelJuego);

  for (final brillo in Brightness.values) {
    testWidgets('los colores de los 30 equipos se leen como texto '
        '(${brillo.name})', (tester) async {
      late BuildContext contexto;
      await tester.pumpWidget(MaterialApp(
        theme: temaDeApp(brillo),
        home: Builder(builder: (context) {
          contexto = context;
          return const SizedBox();
        }),
      ));
      final e = Estilo.de(contexto);

      for (final MapEntry(key: codigo, value: info) in equiposInfo.entries) {
        for (final color in [
          info.colorPrimario,
          info.colorSecundario,
          acentoDeEquipo(info.colorPrimario, info.colorSecundario),
        ]) {
          final legible = colorLegibleComoTexto(color, contexto);
          for (final fondo in [e.fondo, e.panel]) {
            expect(contrasteEntre(legible, fondo), greaterThanOrEqualTo(4.5),
                reason: '$codigo $color');
          }
        }
      }
    });
  }

  testWidgets('en un botón bajo y estrecho el texto va en una línea y cabe',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: temaDeApp(Brightness.dark),
      home: Center(
        child: SizedBox(
          width: 118,
          child: BotonPerfilado(
            texto: 'Temporada',
            icono: Icons.fast_forward,
            color: Colors.white,
            alto: 44,
            onTap: () {},
          ),
        ),
      ),
    ));

    final texto = tester.getRect(find.text('TEMPORADA'));
    final boton = tester.getRect(find.byType(OutlinedButton));
    expect(texto.height, lessThan(30), reason: 'una sola línea');
    expect(boton.contains(texto.topLeft), isTrue);
    expect(boton.contains(texto.bottomRight), isTrue);
  });

  test('«sin firmar» dice cuántas ofertas hay, en todos los idiomas', () {
    final idiomas = <Textos>[
      const TextosEs(), const TextosEn(), const TextosDe(), //
      const TextosFr(), const TextosIt(), const TextosPt(), const TextosZh(),
    ];
    for (final textos in idiomas) {
      expect(textos.sinPatrocinioFirmado(3), contains('3'));
    }
  });
}
