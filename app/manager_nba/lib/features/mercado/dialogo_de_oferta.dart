import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/contratos_repository.dart';
import '../../domain/salarios.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

/// Ofrecerle contrato a un jugador: sueldo y años, con lo que pide como
/// referencia para no ir a ciegas. Es el mismo para renovar a uno tuyo que
/// para fichar a un agente libre: no hay motivo para que una cosa sea más
/// fácil que la otra.
///
/// Se cierra devolviendo lo que conteste [onOfrecer].
class DialogoDeOferta<T> extends StatefulWidget {
  final Jugador jugador;
  final int pide;
  final Future<T> Function(int salario, int anios) onOfrecer;

  const DialogoDeOferta({
    super.key,
    required this.jugador,
    required this.pide,
    required this.onOfrecer,
  });

  @override
  State<DialogoDeOferta<T>> createState() => _DialogoDeOfertaState<T>();
}

class _DialogoDeOfertaState<T> extends State<DialogoDeOferta<T>> {
  late double _salario = widget.pide.toDouble();
  late int _anios = aniosContratoEstimados(edad: widget.jugador.edad);
  bool _enviando = false;

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    final respuesta = await widget.onOfrecer(_salario.round(), _anios);
    if (!mounted) return;
    Navigator.of(context).pop(respuesta);
  }

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final textos = t(context);
    final ratio = _salario / widget.pide;
    final probabilidad = probabilidadDeAceptar(
      salario: _salario.round(),
      pedido: widget.pide,
      anios: _anios,
      edad: widget.jugador.edad,
      ofertasRechazadas: widget.jugador.ofertasRechazadas,
    );
    final respuestas = [
      textos.insultoOferta,
      textos.ofertaImprobable,
      textos.ofertaSePuedePensar,
      textos.ofertaProbableAceptar,
      textos.ofertaSeguraAceptar,
    ];
    final cual = ratio < 0.75
        ? 0
        : probabilidad < 0.25
            ? 1
            : probabilidad < 0.6
                ? 2
                : probabilidad < 0.9
                    ? 3
                    : 4;

    return AlertDialog(
      title: Text(textos.ofertaA(widget.jugador.nombreFicticio)),
      // Ancho fijo: un diálogo se ajusta a su texto más largo, y al cambiar
      // la respuesta se ensanchaba y encogía con cada toque.
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(textos.pideAlAnio(formatearSalario(widget.pide)),
                  style: TextStyle(color: e.textoTenue)),
              const SizedBox(height: 16),
              Text(textos.sueldoLabel(formatearSalario(_salario.round())),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: cifra(e, tamano: 22)),
              Slider(
                value: _salario,
                min: salarioMinimo.toDouble(),
                max: (widget.pide * 1.6)
                    .clamp(salarioMinimo * 2, salarioMaximo)
                    .toDouble(),
                onChanged:
                    _enviando ? null : (v) => setState(() => _salario = v),
              ),
              // Y el alto lo marca siempre la respuesta más larga: están
              // todas puestas, pero solo se ve la que toca.
              Stack(
                children: [
                  for (final (i, respuesta) in respuestas.indexed)
                    Visibility(
                      visible: i == cual,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Text(
                        respuesta,
                        style: TextStyle(
                            fontSize: 13, color: i < 2 ? e.mal : e.textoTenue),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(textos.aniosLabelDosPuntos),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: _enviando || _anios <= 1
                        ? null
                        : () => setState(() => _anios--),
                  ),
                  SizedBox(
                    width: 16,
                    child: Text('$_anios',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: _enviando || _anios >= 5
                        ? null
                        : () => setState(() => _anios++),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        BotonDialogoSecundario(
          texto: textos.cancelar,
          onPressed: _enviando ? null : () => Navigator.of(context).pop(),
        ),
        BotonDialogoPrincipal(
          texto: textos.ofrecer,
          onPressed: _enviando ? null : _enviar,
        ),
      ],
    );
  }
}
