import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/entrenador_usuario_repository.dart';
import '../../domain/entrenamiento_tecnico.dart';
import '../../domain/entrenamiento_tecnico_repository.dart';
import '../../domain/nueva_temporada_repository.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

String nombreFoco(Textos t, FocoEntrenamiento foco) => switch (foco) {
  FocoEntrenamiento.equilibrado => t.focoEquilibradoTecnico,
  FocoEntrenamiento.ataque => t.focoAtaqueTecnico,
  FocoEntrenamiento.defensa => t.focoDefensaTecnico,
  FocoEntrenamiento.tiro => t.focoTiroTecnico,
  FocoEntrenamiento.desarrolloJuvenil => t.focoJuvenilTecnico,
  FocoEntrenamiento.recuperacion => t.focoRecuperacionTecnico,
};

class EntrenamientosTecnicoScreen extends StatefulWidget {
  final AppDatabase db;
  const EntrenamientosTecnicoScreen({super.key, required this.db});

  @override
  State<EntrenamientosTecnicoScreen> createState() => _EntrenamientosTecnicoScreenState();
}

class _EntrenamientosTecnicoScreenState extends State<EntrenamientosTecnicoScreen> {
  late Future<({EstadoEntrenadorUsuario? tecnico, List<Jugador> plantilla, int temporada})>
      _datos = _cargar();
  bool _guardando = false;

  Future<({EstadoEntrenadorUsuario? tecnico, List<Jugador> plantilla, int temporada})>
      _cargar() async {
    final tecnico = await leerEntrenadorUsuario(widget.db);
    final temporada = await leerTemporada(widget.db);
    final equipo = tecnico?.equipo;
    final plantilla = equipo == null ? <Jugador>[] :
      await (widget.db.select(widget.db.jugadores)..where((j) => j.equipo.equals(equipo))).get();
    plantilla.sort((a, b) => b.media.compareTo(a.media));
    return (tecnico: tecnico, plantilla: plantilla, temporada: temporada.numero);
  }

  Future<void> _guardar(FocoEntrenamiento foco, Map<int, FocoEntrenamiento> individuales) async {
    if (_guardando) return;
    setState(() => _guardando = true);
    try {
      await guardarPlanEntrenamiento(widget.db, foco, individuales);
      if (mounted) setState(() => _datos = _cargar());
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    return Scaffold(
      appBar: AppBar(title: Text(textos.entrenamientosTecnico)),
      body: FutureBuilder(future: _datos, builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final tecnico = snap.data!.tecnico;
        if (tecnico?.equipo == null) return const SizedBox.shrink();
        final estado = tecnico!;
        final plan = estado.entrenamiento;
        final mismaTemporada = plan.equipo == estado.equipo && plan.temporada == snap.data!.temporada;
        final plantilla = snap.data!.plantilla;
        final individuales = <int, FocoEntrenamiento>{
          if (plan.equipo == estado.equipo)
            for (final j in plantilla)
              if (plan.individuales.containsKey(j.id)) j.id: plan.individuales[j.id]!,
        };
        return ListView(padding: const EdgeInsets.all(14), children: [
          Text(textos.planGeneralTecnico, style: titular(estilo, tamano: 22)),
          DropdownButton<FocoEntrenamiento>(
            value: plan.general, isExpanded: true,
            onChanged: _guardando ? null : (foco) {
              if (foco != null) _guardar(foco, individuales);
            },
            items: [for (final f in FocoEntrenamiento.values) DropdownMenuItem(
              value: f, child: Text(nombreFoco(textos, f)))],
          ),
          Text(textos.entrenoLimiteTecnico),
          if (plan.general == FocoEntrenamiento.recuperacion) Text(textos.entrenoDescRecuperacionTecnico),
          const SizedBox(height: 14),
          Text('${textos.trabajoIndividualTecnico} · ${individuales.length}/$maximoTrabajoIndividual',
            style: titular(estilo, tamano: 20)),
          if (_guardando) const LinearProgressIndicator(),
          for (final j in plantilla)
            Padding(padding: const EdgeInsets.only(top: 8), child: PanelCortado(
              fondo: estilo.panel, corte: 8,
              child: Padding(padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(j.nombreFicticio, style: titular(estilo, tamano: 17)),
                  DropdownButton<FocoEntrenamiento>(
                    isExpanded: true, value: individuales[j.id] ?? FocoEntrenamiento.equilibrado,
                    onChanged: _guardando || (individuales.length >= maximoTrabajoIndividual &&
                        !individuales.containsKey(j.id)) ? null : (foco) {
                      if (foco == null) return;
                      final nuevo = Map<int, FocoEntrenamiento>.of(individuales);
                      if (foco == FocoEntrenamiento.equilibrado) {
                        nuevo.remove(j.id);
                      } else {
                        nuevo[j.id] = foco;
                      }
                      _guardar(plan.general, nuevo);
                    },
                    items: [for (final f in FocoEntrenamiento.values)
                      DropdownMenuItem(value: f, child: Text(f == FocoEntrenamiento.equilibrado
                        ? textos.sinIndividualTecnico : nombreFoco(textos, f)))],
                  ),
                  Text('${textos.mejorasEntrenoTecnico}: ${mismaTemporada ? plan.mejoras[j.id] ?? 0 : 0}'),
                  if (mismaTemporada)
                    for (final u in (plan.unidades[j.id] ?? const <FocoEntrenamiento, int>{}).entries) ...[
                      Text('${nombreFoco(textos, u.key)} · ${textos.progresoEntrenoTecnico}'),
                      LinearProgressIndicator(value: (u.value / unidadesParaMejora).clamp(0, 1)),
                    ],
                ])),
            )),
        ]);
      }),
    );
  }
}
