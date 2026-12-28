import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/logros_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import 'medalla_de_logro.dart';

/// Mira si acabas de conseguir algún logro y, si es así, lo celebra. Varios
/// de golpe (un anillo suele traer tres o cuatro) salen en un solo aviso.
Future<void> celebrarLogros(BuildContext context, AppDatabase db) async {
  final nuevos = await revisarLogros(db);
  if (nuevos.isEmpty || !context.mounted) return;
  await HapticFeedback.mediumImpact();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) {
      final e = Estilo.de(context);
      final textos = t(context);
      return AlertDialog(
        title: Text(textos.logroConseguido(nuevos.length)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final logro in nuevos)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      MedallaDeLogro(medalla: logro.medalla, tamano: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(textos.logro(logro).titulo,
                                style: titular(e, tamano: 20)),
                            const SizedBox(height: 2),
                            Text(textos.logro(logro).texto),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          BotonDialogoPrincipal(
            texto: textos.entendido,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    },
  );
}
