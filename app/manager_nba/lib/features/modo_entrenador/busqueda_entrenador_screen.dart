import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/calendario_repository.dart';
import '../../domain/equipos_info.dart';
import '../../domain/modo_entrenador_repository.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

class BusquedaEntrenadorScreen extends StatefulWidget {
  final AppDatabase db;
  final EstadoEntrenadorUsuario estado;

  const BusquedaEntrenadorScreen({
    super.key,
    required this.db,
    required this.estado,
  });

  @override
  State<BusquedaEntrenadorScreen> createState() =>
      _BusquedaEntrenadorScreenState();
}

class _BusquedaEntrenadorScreenState extends State<BusquedaEntrenadorScreen> {
  late Future<List<String>> _vacantes;
  bool _ocupado = true;

  @override
  void initState() {
    super.initState();
    _vacantes = vacantesParaEmergencia(widget.db).whenComplete(() {
      if (mounted) setState(() => _ocupado = false);
    });
  }

  Future<void> _avanzar() async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _vacantes = avanzarBusquedaEntrenador(widget.db);
    });
    try {
      await _vacantes;
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _aceptar(String equipo) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      final estado = await aceptarVacanteEntrenador(widget.db, equipo);
      if (mounted) Navigator.pop(context, estado);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: Text(textos.busquedaEntrenador)),
        body: FutureBuilder<List<String>>(
          future: _vacantes,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final vacantes = snap.data ?? [];
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(widget.estado.nombre, style: titular(estilo, tamano: 24)),
                FutureBuilder<DateTime?>(
                  future: fechaActualDeLaLiga(widget.db),
                  builder: (context, fecha) => Text(fecha.data == null
                      ? ''
                      : MaterialLocalizations.of(context).formatFullDate(fecha.data!)),
                ),
                const SizedBox(height: 16),
                if (vacantes.isEmpty) ...[
                  Text(textos.sinVacantesEntrenador),
                  const SizedBox(height: 12),
                  BotonPrincipal(
                    texto: textos.avanzarSemanaEntrenador,
                    color: estilo.marca,
                    icono: Icons.fast_forward,
                    onTap: _ocupado ? null : _avanzar,
                  ),
                ],
                for (final equipo in vacantes)
                  ListTile(
                    leading: PlacaEquipo(
                      codigo: equipo,
                      primario: infoDe(equipo).colorPrimario,
                      secundario: infoDe(equipo).colorSecundario,
                      tamano: 44,
                    ),
                    title: Text(infoDe(equipo).nombreCompleto),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _ocupado ? null : () => _aceptar(equipo),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
