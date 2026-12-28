import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/tutorial_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

/// Envuelve una pantalla y, si la partida lleva tutorial, la explica la
/// primera vez que se abre. Sin tutorial no hace nada.
class ConsejoTutorial extends StatefulWidget {
  final AppDatabase db;
  final PasoTutorial paso;
  final Widget child;

  /// Se llama al cerrar el consejo, haya seguido o dejado el tutorial.
  final VoidCallback? onCerrado;

  const ConsejoTutorial({
    super.key,
    required this.db,
    required this.paso,
    required this.child,
    this.onCerrado,
  });

  @override
  State<ConsejoTutorial> createState() => _ConsejoTutorialState();
}

class _ConsejoTutorialState extends State<ConsejoTutorial> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final salio = await ensenarConsejo(context, widget.db, widget.paso);
      if (salio && mounted) widget.onCerrado?.call();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Enseña el consejo de [paso] si toca, y espera a que se cierre.
/// Devuelve si ha salido.
Future<bool> ensenarConsejo(
    BuildContext context, AppDatabase db, PasoTutorial paso) async {
  if (!await estrenarConsejo(db, paso) || !context.mounted) return false;
  if (!await mostrarConsejo(context, paso)) await terminarTutorial(db);
  return true;
}

/// El mensaje emergente. Devuelve false si se ha pedido dejar el tutorial.
Future<bool> mostrarConsejo(BuildContext context, PasoTutorial paso) async {
  final sigue = await showDialog<bool>(
    context: context,
    builder: (context) {
      final textos = t(context);
      final consejo = textos.consejo(paso);
      return AlertDialog(
        icon: const Icon(Icons.lightbulb_outline),
        title: Text(consejo.titulo),
        content: SingleChildScrollView(child: Text(consejo.texto)),
        actions: [
          // En el último ya no queda nada que dejar.
          if (paso != PasoTutorial.values.last)
            BotonDialogoSecundario(
              texto: textos.tutorialDejar,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          BotonDialogoPrincipal(
            texto: textos.entendido,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      );
    },
  );
  // Cerrarlo tocando fuera es haberlo leído, no dejar el tutorial.
  return sigue ?? true;
}
