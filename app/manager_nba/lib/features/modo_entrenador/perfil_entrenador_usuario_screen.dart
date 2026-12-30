import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/entrenador_usuario_repository.dart';
import '../../domain/habilidades_entrenador.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import 'crear_entrenador_screen.dart';

class PerfilEntrenadorUsuarioScreen extends StatefulWidget {
  final AppDatabase db;
  const PerfilEntrenadorUsuarioScreen({super.key, required this.db});

  @override
  State<PerfilEntrenadorUsuarioScreen> createState() =>
      _PerfilEntrenadorUsuarioScreenState();
}

class _PerfilEntrenadorUsuarioScreenState extends State<PerfilEntrenadorUsuarioScreen> {
  late Future<EstadoEntrenadorUsuario?> _estado = leerEntrenadorUsuario(widget.db);
  bool _guardando = false;

  Future<void> _mejorar(HabilidadEntrenador habilidad) async {
    if (_guardando) return;
    setState(() => _guardando = true);
    try {
      final nuevo = await mejorarHabilidadUsuario(widget.db, habilidad);
      if (mounted) setState(() => _estado = Future.value(nuevo));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.perfilEntrenadorUsuario)),
      body: FutureBuilder<EstadoEntrenadorUsuario?>(
        future: _estado,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final estado = snap.data;
          if (estado == null) return const SizedBox.shrink();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(estado.nombre, style: titular(estilo, tamano: 24)),
              Text('${textos.objetivoVictoriasEntrenador}: ${estado.objetivoVictorias}'),
              Text('${textos.puntosEntrenadorDisponibles}: ${estado.puntosDisponibles}'),
              for (final grupo in GrupoHabilidad.values) ...[
                const SizedBox(height: 16),
                Text(mayus(nombreGrupoEntrenador(textos, grupo)),
                    style: rotulo(estilo)),
                for (final h in HabilidadEntrenador.values.where((h) => h.grupo == grupo))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(textos.nombreHabilidadEntrenador(h)),
                    subtitle: Text('${estado.habilidades.nivel(h)}/$nivelMaximoHabilidad'),
                    trailing: IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: !_guardando &&
                              estado.habilidades.nivel(h) < nivelMaximoHabilidad &&
                              estado.puntosDisponibles >= costeDeMejorar(estado.habilidades.nivel(h))
                          ? () => _mejorar(h)
                          : null,
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
