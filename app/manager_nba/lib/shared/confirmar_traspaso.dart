import 'package:material_ui/material_ui.dart';

import '../data/database/app_database.dart';
import '../domain/picks_repository.dart';
import '../domain/posiciones.dart';
import '../domain/salarios.dart';
import '../i18n/textos.dart';
import 'estilo.dart';

/// La última pregunta antes de cerrar un traspaso, venga de donde venga (la
/// mesa, el buscador o una oferta): no tiene vuelta atrás. Con [aviso] se
/// dice además que tu plantilla se queda coja.
Future<bool> confirmarTraspaso(
  BuildContext context, {
  required List<Jugador> recibes,
  required List<Jugador> entregas,
  List<PickDraft> recibesPicks = const [],
  List<PickDraft> entregasPicks = const [],
  String? aviso,
}) async {
  final cerrar = await showDialog<bool>(
    context: context,
    builder: (context) {
      final textos = t(context);
      return AlertDialog(
        title: Text(textos.cerramosElTraspaso),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PiezasDeTraspaso(
                    titulo: textos.recibesLabel,
                    jugadores: recibes,
                    picks: recibesPicks),
                const SizedBox(height: 14),
                PiezasDeTraspaso(
                    titulo: textos.entregasLabel,
                    jugadores: entregas,
                    picks: entregasPicks),
                if (aviso != null) ...[
                  const SizedBox(height: 14),
                  Text(aviso, style: TextStyle(color: Estilo.de(context).mal)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          BotonDialogoSecundario(
            texto: textos.mejorNo,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          BotonDialogoPrincipal(
            texto: textos.cerrarTraspasoBtn,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      );
    },
  );
  return cerrar ?? false;
}

/// Un lado de un traspaso, pieza a pieza: la media en su placa, el nombre
/// entero y debajo el puesto, el sueldo y los años.
class PiezasDeTraspaso extends StatelessWidget {
  final String titulo;
  final List<Jugador> jugadores;
  final List<PickDraft> picks;

  const PiezasDeTraspaso({
    super.key,
    required this.titulo,
    required this.jugadores,
    required this.picks,
  });

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(mayus(titulo), style: rotulo(e)),
        if (jugadores.isEmpty && picks.isEmpty)
          Text('—', style: titular(e, color: e.textoTenue)),
        for (final j in jugadores)
          _pieza(
            e,
            placa: PlacaMedia(media: j.media, tamano: 34),
            nombre: j.nombreFicticio,
            detalle: '${etiquetaPosicion(j)} · ${formatearSalario(j.salario)}'
                ' · ${t(context).aniosDeContrato(j.aniosContrato)}',
          ),
        for (final p in picks)
          _pieza(
            e,
            placa: SizedBox(
                width: 34,
                child: Icon(Icons.confirmation_number_outlined,
                    size: 22, color: e.textoTenue)),
            nombre: etiquetaDePick(p),
          ),
      ],
    );
  }

  Widget _pieza(Estilo e,
          {required Widget placa, required String nombre, String? detalle}) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            placa,
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: titular(e, tamano: 16)),
                  if (detalle != null)
                    Text(detalle,
                        style: TextStyle(fontSize: 13, color: e.textoTenue)),
                ],
              ),
            ),
          ],
        ),
      );
}
