import 'package:material_ui/material_ui.dart';

import '../../domain/equipos_info.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

class OfertasInicialesEntrenadorScreen extends StatelessWidget {
  final List<OfertaInicialEntrenador> ofertas;
  const OfertasInicialesEntrenadorScreen({super.key, required this.ofertas});

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.elegirEquipo)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final oferta in ofertas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PanelCortado(
                    fondo: estilo.panel,
                    corte: 10,
                    borde: Border.all(color: estilo.linea),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                      leading: PlacaEquipo(
                        codigo: oferta.equipo,
                        primario: infoDe(oferta.equipo).colorPrimario,
                        secundario: infoDe(oferta.equipo).colorSecundario,
                        tamano: 44,
                      ),
                      title: Text(infoDe(oferta.equipo).nombreCompleto),
                      subtitle: Text(
                        '${textos.mediaJugador(oferta.media.round())} · '
                        '${textos.objetivoVictoriasEntrenador}: ${oferta.objetivoVictorias}\n'
                        '${textos.plazoEntrenador}: ${oferta.plazo}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop<String>(context, oferta.equipo),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
