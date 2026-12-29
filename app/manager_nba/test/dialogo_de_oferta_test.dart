import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/contratos_repository.dart';
import 'package:manager_nba/features/mercado/dialogo_de_oferta.dart';
import 'package:manager_nba/i18n/textos.dart';

/// La ventana de renovar o fichar no puede cambiar de tamaño mientras se
/// mueve el sueldo o los años: el botón se escapaba de debajo del dedo.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final idioma in Idioma.values) {
    testWidgets('no cambia de tamaño al mover la oferta (${idioma.name})',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      late Jugador jugador;
      await tester.runAsync(() async {
        await importarJugadoresSiHaceFalta(db);
        jugador = (await db.select(db.jugadores).get())
            .reduce((a, b) => a.media >= b.media ? a : b);
      });

      await tester.pumpWidget(MaterialApp(
        home: Idiomas(
          textos: textosDe(idioma),
          child: Scaffold(
            body: DialogoDeOferta<void>(
              jugador: jugador,
              pide: valorDeMercado(jugador),
              onOfrecer: (_, _) async {},
            ),
          ),
        ),
      ));
      Size tamano() => tester.getSize(find
          .descendant(
              of: find.byType(AlertDialog), matching: find.byType(Material))
          .first);
      final alAbrir = tamano();

      final slider = tester.widget<Slider>(find.byType(Slider));
      for (final parte in [0.0, 0.3, 0.45, 0.5, 0.55, 0.65, 1.0]) {
        slider.onChanged!(slider.min + (slider.max - slider.min) * parte);
        await tester.pump();
        expect(tamano(), alAbrir, reason: 'con el sueldo al $parte');
      }
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byIcon(Icons.remove_circle_outline));
        await tester.pump();
        expect(tamano(), alAbrir);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
