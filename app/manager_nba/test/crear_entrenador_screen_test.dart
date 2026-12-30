import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:manager_nba/features/modo_entrenador/crear_entrenador_screen.dart';
import 'package:manager_nba/i18n/textos.dart';
import 'package:manager_nba/shared/estilo.dart';

import 'tipografia_de_prueba.dart';

void main() {
  setUpAll(cargarTipografiaDelJuego);

  testWidgets('creacion de entrenador a 390 px en los siete idiomas',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final idioma in Idioma.values) {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(idioma),
        theme: temaDeApp(Brightness.dark),
        home: Idiomas(
          textos: textosDe(idioma),
          child: const CrearEntrenadorScreen(),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Prueba');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final subir = find.byKey(const ValueKey('subir_labia'));
      await tester.scrollUntilVisible(subir, 200,
          scrollable: find.descendant(
            of: find.byType(ListView), matching: find.byType(Scrollable),
          ).first);
      for (var i = 0; i < 4; i++) {
        await tester.tap(subir);
        await tester.pumpAndSettle();
      }
      expect(tester.widget<IconButton>(subir).onPressed, isNull);
      expect(tester.takeException(), isNull, reason: idioma.nombre);
    }
  });
}
