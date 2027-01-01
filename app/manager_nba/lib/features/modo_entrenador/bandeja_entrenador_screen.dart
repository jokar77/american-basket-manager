import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/bandeja_entrenador.dart';
import '../../domain/bandeja_entrenador_repository.dart';
import '../../domain/calendario_repository.dart';
import '../../domain/tipo_evento_temporada.dart';
import '../../domain/entrenador_usuario_repository.dart';
import '../../domain/nueva_temporada_repository.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import 'direccion_deportiva_screen.dart';

class BandejaEntrenadorScreen extends StatefulWidget {
  final AppDatabase db;
  const BandejaEntrenadorScreen({super.key, required this.db});

  @override
  State<BandejaEntrenadorScreen> createState() => _BandejaEntrenadorScreenState();
}

class _BandejaEntrenadorScreenState extends State<BandejaEntrenadorScreen> {
  late Future<({EstadoEntrenadorUsuario? estado, int temporada,
    List<Jugador> plantilla, Set<TipoMensajeTecnico> cerrados})> _datos = _cargar();
  bool _guardando = false;

  Future<({EstadoEntrenadorUsuario? estado, int temporada, List<Jugador> plantilla, Set<TipoMensajeTecnico> cerrados})>
      _cargar() async {
    final estado = await leerEntrenadorUsuario(widget.db);
    final temporada = await leerTemporada(widget.db);
    final plantilla = estado?.equipo == null ? <Jugador>[] :
      await (widget.db.select(widget.db.jugadores)
        ..where((j) => j.equipo.equals(estado!.equipo!) & j.retirado.equals(false))).get();
    plantilla.sort((a, b) => b.media.compareTo(a.media));
    final equipo = estado?.equipo;
    final cerrados = <TipoMensajeTecnico>{};
    if (equipo != null) {
      if (await haPasadoFechaLimite(widget.db, equipo, TipoEventoTemporada.fechaLimiteTraspasos)) {
        cerrados.add(TipoMensajeTecnico.traspasos);
      }
      if (await haPasadoFechaLimite(widget.db, equipo, TipoEventoTemporada.finAgenciaLibre)) {
        cerrados.add(TipoMensajeTecnico.agenciaLibre);
      }
    }
    return (estado: estado, temporada: temporada.numero, plantilla: plantilla, cerrados: cerrados);
  }

  Future<void> _actuar(MensajeTecnico m, [int? opcion]) async {
    if (_guardando) return;
    setState(() => _guardando = true);
    try {
      if (opcion == null) {
        await leerMensajeTecnico(widget.db, m.id);
      } else {
        await responderMensajeTecnico(widget.db, m.id, opcion);
      }
      if (mounted) setState(() => _datos = _cargar());
      if (mounted && opcion == 0 && (m.tipo == TipoMensajeTecnico.traspasos ||
          m.tipo == TipoMensajeTecnico.agenciaLibre)) {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (context) => DireccionDeportivaScreen(db: widget.db),
        ));
        if (mounted) setState(() => _datos = _cargar());
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(textos.bandejaTecnico),
          bottom: TabBar(tabs: [
            Tab(text: textos.bandejaTecnico),
            Tab(text: textos.vestuarioTecnico),
          ]),
        ),
        body: FutureBuilder(
          future: _datos,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final datos = snap.data!;
            final estado = datos.estado;
            if (estado == null) return const SizedBox.shrink();
            final bandeja = estado.bandeja;
            return TabBarView(children: [
              ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: bandeja.mensajes.length + 1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Column(children: [
                          SwitchListTile(
                            title: Text(textos.pausarMercadoTecnico), value: bandeja.pausarMercado,
                            onChanged: (v) async {
                              await guardarPausasTecnico(widget.db, mercado: v);
                              if (mounted) setState(() => _datos = _cargar());
                            },
                          ),
                          SwitchListTile(
                            title: Text(textos.pausarGravesTecnico), value: bandeja.pausarGraves,
                            onChanged: (v) async {
                              await guardarPausasTecnico(widget.db, graves: v);
                              if (mounted) setState(() => _datos = _cargar());
                            },
                          ),
                          if (bandeja.mensajes.isEmpty) Text(textos.mensajesVaciosTecnico),
                          ]);
                        }
                        final m = bandeja.mensajes[i - 1];
                        return _tarjeta(m, m.equipo == estado.equipo &&
                            m.temporada == datos.temporada && !datos.cerrados.contains(m.tipo) &&
                            !bandeja.avisoSuperado(m));
                      },
                    ),
              ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  for (final j in datos.plantilla)
                    Builder(builder: (context) {
                      final estilo = Estilo.de(context);
                      final r = bandeja.equipoRevision == estado.equipo
                          ? bandeja.relacionDe(j.id) : const RelacionTecnica();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PanelCortado(
                          fondo: estilo.panel, corte: 8,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(j.nombreFicticio, style: titular(estilo, tamano: 17)),
                              _indicador(textos.satisfaccionTecnico, r.satisfaccion),
                              _indicador(textos.relacionTecnico, r.relacion),
                            ]),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _indicador(String texto, int valor) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$texto: $valor/100'),
      LinearProgressIndicator(value: valor / 100),
    ]),
  );

  Widget _tarjeta(MensajeTecnico m, bool vigente) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    final contenido = switch (m.tipo) {
      TipoMensajeTecnico.bienvenida => textos.bienvenidaTecnico,
      TipoMensajeTecnico.traspasos => textos.cierreTraspasosTecnico,
      TipoMensajeTecnico.agenciaLibre => textos.cierreAgenciaTecnico,
      TipoMensajeTecnico.minutos => textos.quejaMinutosTecnico,
      TipoMensajeTecnico.pelea => textos.peleaTecnico,
      TipoMensajeTecnico.pideTraspaso => textos.pideTraspasoTecnico,
      TipoMensajeTecnico.noRenueva => textos.noRenuevaTecnico,
      TipoMensajeTecnico.critica => textos.criticaTecnico,
      TipoMensajeTecnico.prensa => textos.prensaTecnico,
      TipoMensajeTecnico.ultimatum => textos.avisoUltimatumTecnico,
      TipoMensajeTecnico.despido => textos.avisoDespidoTecnico,
      TipoMensajeTecnico.peticionAceptada => textos.peticionPrioridadTecnico,
      TipoMensajeTecnico.peticionRechazada => textos.peticionNoAprobadaTecnico,
    };
    final opciones = switch (m.tipo) {
      TipoMensajeTecnico.traspasos || TipoMensajeTecnico.agenciaLibre =>
        [textos.pedirRefuerzoTecnico, textos.mantenerPlantillaTecnico],
      TipoMensajeTecnico.minutos => [textos.revisarMinutosTecnico, textos.mantenerRolTecnico],
      TipoMensajeTecnico.pelea => [textos.mediarTecnico, textos.apoyarPrimeroTecnico],
      TipoMensajeTecnico.critica => [textos.escucharCriticaTecnico, textos.defenderSistemaTecnico],
      TipoMensajeTecnico.prensa => [textos.repartirMeritoTecnico, textos.asumirMeritoTecnico],
      _ => <String>[],
    };
    final fecha = '${m.fecha.day}/${m.fecha.month}/${m.fecha.year}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PanelCortado(
        fondo: estilo.panel, corte: 10,
        borde: Border.all(color: m.leido ? estilo.linea : estilo.texto),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(m.leido ? Icons.drafts : Icons.mail_outline, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('${m.equipo} · $fecha', style: rotulo(estilo))),
            ]),
            const SizedBox(height: 8),
            if (m.nombres.isNotEmpty)
              Text(m.nombres.join(' · '), style: titular(estilo, tamano: 17)),
            Text(contenido),
            if (m.tipo == TipoMensajeTecnico.peticionAceptada ||
                m.tipo == TipoMensajeTecnico.peticionRechazada ||
                (vigente && (m.tipo == TipoMensajeTecnico.pideTraspaso ||
                    m.tipo == TipoMensajeTecnico.noRenueva)))
              TextButton(onPressed: () async {
                await leerMensajeTecnico(widget.db, m.id);
                if (!mounted) return;
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (context) => DireccionDeportivaScreen(db: widget.db),
                ));
                if (mounted) setState(() => _datos = _cargar());
              }, child: Text(textos.directorDeportivoTecnico)),
            if (m.respuesta != null && opciones.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('${textos.respuestaGuardadaTecnico}: ${opciones[m.respuesta!]}'),
              )
            else if (vigente && m.requiereRespuesta)
              for (final (i, opcion) in opciones.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(width: double.infinity, child: OutlinedButton(
                    onPressed: _guardando ? null : () => _actuar(m, i),
                    child: Text(opcion, textAlign: TextAlign.center),
                  )),
                )
            else ...[
              if (!vigente) Text(textos.mensajeArchivoTecnico),
              if (!m.leido) TextButton(
                onPressed: _guardando ? null : () => _actuar(m),
                child: Text(textos.marcarLeidoTecnico),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
