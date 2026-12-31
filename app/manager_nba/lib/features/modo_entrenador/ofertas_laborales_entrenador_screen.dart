import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/entrenador_usuario_repository.dart';
import '../../domain/equipos_info.dart';
import '../../domain/ofertas_laborales_repository.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

class OfertasLaboralesEntrenadorScreen extends StatefulWidget {
  final AppDatabase db;
  final VoidCallback onContinuar;
  const OfertasLaboralesEntrenadorScreen({
    super.key,
    required this.db,
    required this.onContinuar,
  });

  @override
  State<OfertasLaboralesEntrenadorScreen> createState() =>
      _OfertasLaboralesEntrenadorScreenState();
}

class _OfertasLaboralesEntrenadorScreenState
    extends State<OfertasLaboralesEntrenadorScreen> {
  late final _estado = leerEntrenadorUsuario(widget.db);
  bool _procesando = false;

  Future<void> _elegir(String? equipo) async {
    if (_procesando) return;
    setState(() => _procesando = true);
    try {
      await resolverOfertaLaboral(widget.db, equipo);
      if (mounted) widget.onContinuar();
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.ofertasVeranoEntrenador),
        automaticallyImplyLeading: false),
      body: FutureBuilder<EstadoEntrenadorUsuario?>(
        future: _estado,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final estado = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(estado.nombre, style: titular(estilo, tamano: 24)),
              Text('${textos.prestigioEntrenador}: ${estado.prestigio}/100'),
              Text('${textos.confianzaDirectivaEntrenador}: ${estado.confianza}/100'),
              Text('${textos.diferenciaObjetivoEntrenador}: '
                '${estado.diferenciaObjetivo >= 0 ? "+" : ""}${estado.diferenciaObjetivo}'),
              const SizedBox(height: 16),
              for (final oferta in estado.ofertasLaborales)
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
                      title: Text(oferta.continuidad
                          ? textos.continuidadEntrenador
                          : infoDe(oferta.equipo).nombreCompleto),
                      subtitle: Text(
                        '${textos.sueldo}: ${(oferta.salario / 1000000).toStringAsFixed(1)}M\n'
                        '${textos.plazoEntrenador}: ${oferta.anios}\n'
                        '${textos.objetivoVictoriasEntrenador}: ${oferta.objetivo}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _procesando ? null : () => _elegir(oferta.equipo),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              BotonPerfilado(
                texto: textos.buscarOtroBanquillo,
                color: estilo.texto,
                icono: Icons.search,
                onTap: _procesando ? null : () => _elegir(null),
              ),
            ],
          );
        },
      ),
    );
  }
}
