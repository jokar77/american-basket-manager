import 'package:material_ui/material_ui.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

/// Por qué has ganado o perdido: los puntos que te ha dado o quitado cada
/// cosa, de más a menos, y qué puedes hacer con lo que falla.
///
/// Con varios partidos enseña la media: ahí la suerte se compensa sola y
/// queda lo que de verdad le pasa a tu equipo.
class PanelPorQue extends StatelessWidget {
  final String equipo;
  final List<sim.Boxscore> partidos;

  const PanelPorQue({super.key, required this.equipo, required this.partidos});

  static const _maxFilas = 6;

  @override
  Widget build(BuildContext context) {
    final porQues = [
      for (final p in partidos) ?p.porQuePara(equipo),
    ];
    // Un All-Star, un partido entre otros dos o uno guardado de antes.
    if (porQues.isEmpty) return const SizedBox.shrink();

    final e = Estilo.de(context);
    final textos = t(context);
    final media = sim.PorQue.media(porQues);
    final varios = porQues.length > 1;
    final filas = [
      for (final f in sim.FactorDePartido.values)
        if (media[f].abs() >= 0.5) (factor: f, puntos: media[f]),
    ]..sort((a, b) => b.puntos.abs().compareTo(a.puntos.abs()));
    final visibles = filas.take(_maxFilas).toList();
    if (visibles.isEmpty) return const SizedBox.shrink();
    final tope = visibles.first.puntos.abs();

    // Un consejo solo, el de lo peor que se puede arreglar: cinco a la vez
    // no los sigue nadie.
    final aMejorar = filas
        .where((f) => f.factor.seTrabaja && f.puntos <= -1)
        .firstOrNull
        ?.factor;

    return PanelCortado(
      fondo: e.panel,
      corte: 12,
      borde: Border.all(color: e.linea),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              mayus(varios
                  ? textos.queHaPesado
                  : partidos.first.ganador == equipo
                      ? textos.porQueHasGanado
                      : textos.porQueHasPerdido),
              style: titular(e, tamano: 17),
            ),
            const SizedBox(height: 2),
            Text(varios ? textos.puntosPorPartido : textos.puntosDeCadaCosa,
                style: TextStyle(fontSize: 12, color: e.textoTenue)),
            const SizedBox(height: 8),
            for (final f in visibles)
              _Fila(
                nombre: textos.factorDePartido(f.factor),
                puntos: f.puntos,
                proporcion: f.puntos.abs() / tope,
                conDecimal: varios,
              ),
            if (aMejorar != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, size: 18, color: e.marca),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(textos.consejoDePartido(aMejorar),
                        style: TextStyle(fontSize: 13, color: e.texto)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final String nombre;
  final double puntos;

  /// Lo que ocupa su barra, de 0 a 1.
  final double proporcion;
  final bool conDecimal;

  const _Fila({
    required this.nombre,
    required this.puntos,
    required this.proporcion,
    required this.conDecimal,
  });

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final color = puntos > 0 ? e.bien : e.mal;
    final valor = puntos
        .abs()
        .toStringAsFixed(conDecimal ? 1 : 0)
        .replaceAll('.', ',');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: TextStyle(fontSize: 13.5, color: e.texto)),
                const SizedBox(height: 4),
                FractionallySizedBox(
                  widthFactor: proporcion,
                  child: Container(height: 4, color: color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 56,
            child: Text('${puntos > 0 ? '+' : '−'}$valor',
                textAlign: TextAlign.right,
                style: cifra(e, tamano: 19, color: color)),
          ),
        ],
      ),
    );
  }
}
