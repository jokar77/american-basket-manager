import 'package:material_ui/material_ui.dart';

import '../../domain/salarios.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

/// Lo que te queda para sueldos, en grande: es el número con el que se
/// decide todo en renovaciones y en la agencia libre.
class DineroDisponible extends StatelessWidget {
  final int espacio;

  const DineroDisponible({super.key, required this.espacio});

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final pasado = espacio < 0;
    final color = pasado ? e.mal : e.bien;
    return PanelCortado(
      fondo: e.panel,
      barraIzquierda: color,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(mayus(t(context).dineroDisponible),
                  style: rotulo(e, tamano: 12)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  pasado
                      ? '-${formatearSalario(-espacio)}'
                      : formatearSalario(espacio),
                  style: cifra(e, tamano: 40, color: color),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                pasado
                    ? t(context).porEncimaDelTopeSoloMinimo
                    : t(context).elTopeSalarialEs(formatearSalario(topeSalarial)),
                style: TextStyle(fontSize: 13, color: e.textoTenue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
