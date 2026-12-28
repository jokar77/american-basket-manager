import 'package:material_ui/material_ui.dart';

import '../../domain/logros_repository.dart';
import '../../shared/estilo.dart';

/// La medalla de un logro: de su metal si lo tienes, y gris con un candado
/// si no.
class MedallaDeLogro extends StatelessWidget {
  final Medalla medalla;
  final bool conseguido;
  final double tamano;

  const MedallaDeLogro({
    super.key,
    required this.medalla,
    this.conseguido = true,
    this.tamano = 44,
  });

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final (claro, oscuro) = switch (medalla) {
      Medalla.bronce => (const Color(0xFFE0A070), const Color(0xFFA5622F)),
      Medalla.plata => (const Color(0xFFE6EAEF), const Color(0xFF98A2AE)),
      Medalla.oro => (const Color(0xFFFFDD75), const Color(0xFFCB9312)),
    };
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: conseguido ? null : e.panelApagado,
        gradient: conseguido
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [claro, oscuro],
              )
            : null,
        border: Border.all(
            color: conseguido ? oscuro : e.lineaFuerte, width: tamano / 22),
      ),
      child: Icon(
        conseguido ? Icons.emoji_events : Icons.lock_outline,
        size: tamano * 0.52,
        color: conseguido ? const Color(0xFF2A1B08) : e.textoTenue,
      ),
    );
  }
}
