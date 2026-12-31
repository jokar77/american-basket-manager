import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/entrenador_usuario_repository.dart';
import '../../domain/equipos_especiales.dart';
import '../../domain/peticiones_entrenador.dart';
import '../../domain/peticiones_entrenador_repository.dart';
import '../../domain/partida_entrenador.dart';
import '../../domain/posiciones.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

String nombrePeticion(Textos t, TipoPeticionTecnica tipo) => switch (tipo) {
  TipoPeticionTecnica.fichar => t.solicitudFichajeTecnico,
  TipoPeticionTecnica.refuerzoPorPuesto => t.solicitudPuestoTecnico,
  TipoPeticionTecnica.salida => t.solicitudSalidaTecnico,
  TipoPeticionTecnica.renovar => t.solicitudRenovarTecnico,
  TipoPeticionTecnica.imprescindible => t.solicitudImprescindibleTecnico,
  TipoPeticionTecnica.draft => t.solicitudDraftTecnico,
};

String motivoPeticion(Textos t, MotivoPeticionTecnica motivo) => switch (motivo) {
  MotivoPeticionTecnica.pendiente => t.peticionPendienteTecnico,
  MotivoPeticionTecnica.realizada => t.peticionRealizadaTecnico,
  MotivoPeticionTecnica.prioridadAceptada => t.peticionPrioridadTecnico,
  MotivoPeticionTecnica.sinPresupuesto => t.peticionPresupuestoTecnico,
  MotivoPeticionTecnica.noHayAcuerdo => t.peticionAcuerdoTecnico,
  MotivoPeticionTecnica.noEsPrioridad => t.peticionNoPrioridadTecnico,
  MotivoPeticionTecnica.mercadoCerrado => t.peticionMercadoCerradoTecnico,
  MotivoPeticionTecnica.plantillaCompleta => t.peticionPlantillaTecnico,
  MotivoPeticionTecnica.jugadorNoDisponible => t.peticionJugadorTecnico,
  MotivoPeticionTecnica.protegePlantilla => t.peticionProtegidoTecnico,
};

class DireccionDeportivaScreen extends StatefulWidget {
  final AppDatabase db;
  const DireccionDeportivaScreen({super.key, required this.db});

  @override
  State<DireccionDeportivaScreen> createState() => _DireccionDeportivaScreenState();
}

class _DireccionDeportivaScreenState extends State<DireccionDeportivaScreen> {
  late Future<({EstadoEntrenadorUsuario? tecnico, List<Jugador> jugadores})> _datos = _cargar();
  TipoPeticionTecnica _tipo = TipoPeticionTecnica.fichar;
  String _busqueda = '';
  bool _enviando = false;

  Future<({EstadoEntrenadorUsuario? tecnico, List<Jugador> jugadores})> _cargar() async {
    final tecnico = await leerEntrenadorUsuario(widget.db);
    final jugadores = await (widget.db.select(widget.db.jugadores)
      ..where((j) => j.retirado.equals(false))).get();
    jugadores.sort((a, b) => b.media.compareTo(a.media));
    return (tecnico: tecnico, jugadores: jugadores);
  }

  Future<void> _pedir(String objetivo, {int? jugadorId, String? puesto}) async {
    if (_enviando) return;
    final textos = t(context);
    final tipo = _tipo;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(nombrePeticion(textos, tipo)),
        content: Text('$objetivo\n\n${textos.confirmarPeticionTecnico}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(textos.cancelar)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(textos.enviarPeticionTecnico)),
        ],
      ),
    );
    if (!mounted || confirmado != true) return;
    setState(() => _enviando = true);
    try {
      final resultado = await solicitarAlDirector(widget.db, tipo, jugadorId: jugadorId, puesto: puesto);
      if (!mounted) return;
      setState(() => _datos = _cargar());
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(textos.directorDeportivoTecnico),
          content: Text([motivoPeticion(textos, resultado.motivo),
            if (resultado.detalle.isNotEmpty) resultado.detalle].join('\n\n')),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(textos.aceptar))],
        ),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    return DefaultTabController(length: 2, child: Scaffold(
      appBar: AppBar(title: Text(textos.directorDeportivoTecnico),
        bottom: TabBar(tabs: [Tab(text: textos.enviarPeticionTecnico), Tab(text: textos.peticionesTecnico)])),
      body: FutureBuilder(future: _datos, builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final tecnico = snap.data!.tecnico;
        if (tecnico?.equipo == null) return const SizedBox.shrink();
        final estado = tecnico!;
        final porPuesto = _tipo == TipoPeticionTecnica.refuerzoPorPuesto || _tipo == TipoPeticionTecnica.draft;
        final jugadores = snap.data!.jugadores.where((j) {
          if (!j.nombreFicticio.toLowerCase().contains(_busqueda.toLowerCase())) return false;
          if (_tipo == TipoPeticionTecnica.fichar) {
            return j.equipo != estado.equipo && (esFranquicia(j.equipo) || j.equipo == equipoAgenciaLibre);
          }
          return j.equipo == estado.equipo && (_tipo != TipoPeticionTecnica.renovar || j.aniosContrato <= 1);
        }).toList();
        return TabBarView(children: [
          Column(children: [
            Padding(padding: const EdgeInsets.all(14), child: Column(children: [
              DropdownButton<TipoPeticionTecnica>(isExpanded: true, value: _tipo,
                onChanged: _enviando ? null : (v) {
                  if (v != null) setState(() { _tipo = v; _busqueda = ''; });
                },
                items: [for (final tipo in TipoPeticionTecnica.values)
                  DropdownMenuItem(value: tipo, child: Text(nombrePeticion(textos, tipo),
                    overflow: TextOverflow.ellipsis))],
              ),
              if (!porPuesto) TextField(
                key: ValueKey(_tipo),
                onChanged: (v) => setState(() => _busqueda = v),
                decoration: InputDecoration(labelText: textos.buscarJugadorTecnico, prefixIcon: const Icon(Icons.search)),
              ),
            ])),
            if (_enviando) const LinearProgressIndicator(),
            Expanded(child: porPuesto
              ? ListView(children: [for (final p in posicionesEquipo)
                  ListTile(title: Text(p), trailing: const Icon(Icons.chevron_right),
                    onTap: _enviando ? null : () => _pedir(p, puesto: p))])
              : ListView.builder(itemCount: jugadores.length, itemBuilder: (context, i) {
                  final j = jugadores[i];
                  return ListTile(
                    title: Text(j.nombreFicticio), subtitle: Text('${j.equipo} · ${etiquetaPosicion(j)} · ${j.media}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _enviando ? null : () => _pedir(j.nombreFicticio, jugadorId: j.id),
                  );
                })),
          ]),
          estado.peticiones.isEmpty ? Center(child: Text(textos.sinPeticionesTecnico))
            : ListView.builder(padding: const EdgeInsets.all(14), itemCount: estado.peticiones.length,
                itemBuilder: (context, i) {
                  final p = estado.peticiones[i];
                  final e = Estilo.de(context);
                  return Padding(padding: const EdgeInsets.only(bottom: 8), child: PanelCortado(
                    fondo: e.panel, corte: 8, child: Padding(padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${p.equipo} · ${nombrePeticion(textos, p.tipo)}', style: rotulo(e)),
                        Text(p.objetivo, style: titular(e, tamano: 17)),
                        Text(motivoPeticion(textos, p.motivo)),
                        if (p.detalle.isNotEmpty) Text(p.detalle),
                      ])),
                  ));
                }),
        ]);
      }),
    ));
  }
}
