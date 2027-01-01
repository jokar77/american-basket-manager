import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/modo_carrera_repository.dart' show PuestoSeleccion, TorneoSeleccion;
import '../../domain/patrimonio_jugador_repository.dart';
import '../../domain/progreso_global_jugador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import '../../shared/numeros.dart';

/// Las vitrinas ocupan el lugar del museo monolítico: cada sala se abre
/// por separado y sus ampliaciones permiten mostrar más piezas.
class MuseoJugadorPanel extends StatefulWidget {
  const MuseoJugadorPanel({super.key, required this.db, required this.registro, this.onPatrimonioChanged});
  final VoidCallback? onPatrimonioChanged;
  final AppDatabase db;
  final RegistroJugadores registro;

  @override
  State<MuseoJugadorPanel> createState() => _MuseoJugadorPanelState();
}

class _MuseoJugadorPanelState extends State<MuseoJugadorPanel> {
  late Future<PatrimonioJugador> _datos = leerPatrimonioJugador(widget.db);
  bool _comprando = false;
  final _limites = <SalaMuseoJugador, int>{};

  Future<void> _ampliar(SalaMuseoJugador sala, int nivel) async {
    if (_comprando) return;
    final textos = t(context);
    setState(() => _comprando = true);
    try {
      final si = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_nombreSala(textos, sala)),
          content: Text('${textos.museoNivelJugador} $nivel · '
              '${_dinero(SalaMuseoJugador.precios[nivel - 1])}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false),
                child: Text(textos.cancelar)),
            TextButton(onPressed: () => Navigator.pop(context, true),
                child: Text(textos.aceptar)),
          ],
        ),
      );
      if (si != true || !mounted) return;
      final resultado = await ampliarSalaMuseoJugador(widget.db, sala, nivel);
      if (!mounted) return;
      setState(() => _datos = leerPatrimonioJugador(widget.db));
      if (resultado == ResultadoCompraLegado.comprado) widget.onPatrimonioChanged?.call();
      if (resultado == ResultadoCompraLegado.fondosInsuficientes) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(textos.museoFondosJugador)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(textos.noSePudoCargarResumen(error.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _comprando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final e = Estilo.de(context);
    return FutureBuilder<PatrimonioJugador>(
      future: _datos,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(textos.noSePudoCargarResumen(
              snapshot.error.toString())));
        }
        final p = snapshot.data;
        if (p == null) return const Center(child: CircularProgressIndicator());
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/museo_leyendas.jpg',
                    width: double.infinity, height: 150, fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 12),
                PanelCortado(
                  fondo: e.panel,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(textos.museoSaldoJugador,
                            style: TextStyle(color: e.textoTenue)),
                        Text(_dinero(p.disponible), style: cifra(e, tamano: 27)),
                        const SizedBox(height: 12),
                        Text('${textos.museoSalasJugador} · '
                            '${p.salasAbiertas} / ${SalaMuseoJugador.values.length}'),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: p.salasAbiertas / SalaMuseoJugador.values.length,
                          color: e.marca,
                        ),
                        const SizedBox(height: 10),
                        Text('${textos.museoNivelJugador} · ${p.nivelesMuseo} / 24'),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: p.nivelesMuseo / 24,
                            color: e.bien),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _logrosMuseo(context, p),
                const SizedBox(height: 16),
                for (final sala in SalaMuseoJugador.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _sala(context, sala, p),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _logrosMuseo(BuildContext context, PatrimonioJugador p) {
    final t0 = t(context);
    final e = Estilo.de(context);
    final anillos = p.nivelSala(SalaMuseoJugador.campeones) == 0 ? 0 :
        widget.registro.leyendas.fold<int>(0, (n,r) => n + r.anillos);
    final estatuas = p.nivelSala(SalaMuseoJugador.inmortalidad) == 0 ? 0 :
        _piezas(t0, SalaMuseoJugador.inmortalidad, widget.registro.leyendas).length;
    final metas = [
      for (final objetivo in [1, 4, 8])
        (label: t0.museoSalasJugador, actual: p.salasAbiertas, objetivo: objetivo),
      (label: t0.museoNivelJugador, actual: p.nivelesMuseo, objetivo: 24),
      (label: t0.campeonatosJugador, actual: anillos, objetivo: 100),
      (label: t0.museoInmortalidadJugador, actual: estatuas, objetivo: 10),
    ];
    return PanelCortado(
      fondo: e.panel,
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          title: Text(t0.logros, style: titular(e)),
          subtitle: Text(t0.nDeTotal(metas.where((m) => m.actual >= m.objetivo).length, metas.length)),
          childrenPadding: const EdgeInsets.all(14),
          children: [
            for (final m in metas) ...[
              Row(
                children: [
                  Icon(m.actual >= m.objetivo ? Icons.check_circle : Icons.lock_outline,
                      color: m.actual >= m.objetivo ? e.bien : e.textoTenue),
                  const SizedBox(width: 8),
                  Expanded(child: Text(m.label)),
                  Text('${m.actual} / ${m.objetivo}'),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(value: (m.actual / m.objetivo).clamp(0, 1).toDouble(),
                  color: m.actual >= m.objetivo ? e.bien : e.marca),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sala(BuildContext context, SalaMuseoJugador sala, PatrimonioJugador p) {
    final textos = t(context);
    final e = Estilo.de(context);
    final nivel = p.nivelSala(sala);
    final proximo = nivel < SalaMuseoJugador.precios.length
        ? SalaMuseoJugador.precios[nivel] : null;
    final piezas = _piezas(textos, sala, widget.registro.leyendas);
    final limite = nivel == 3 ? (_limites[sala] ?? 30) : const [0, 3, 10][nivel];
    final expuestas = piezas.take(limite).toList();
    final salaFama = sala == SalaMuseoJugador.fama;
    return PanelCortado(
      fondo: nivel == 0 ? e.panelSuave : e.panel,
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          key: PageStorageKey(sala.name),
          leading: Icon(_icono(sala), size: 30,
              color: nivel == 0 ? e.textoTenue : e.marca),
          title: Text(_nombreSala(textos, sala), style: titular(e, tamano: 20)),
          subtitle: Text(
            nivel == 0
                ? '${textos.museoAbrirJugador} · ${_dinero(proximo!)}'
                : '${textos.museoNivelJugador} $nivel / 3 · '
                    '${expuestas.length} / ${piezas.length} ${textos.museoPiezasJugador.toLowerCase()}',
            style: TextStyle(color: e.textoTenue),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (salaFama)
              Padding(padding: const EdgeInsets.only(bottom: 8),
                  child: Text(textos.salonFamaDetalleJugador)),
            if (sala == SalaMuseoJugador.inmortalidad)
              Padding(padding: const EdgeInsets.only(bottom: 8),
                  child: Text(textos.museoRequisitoEstatuaJugador)),
            if (nivel > 0) ...[
              if (piezas.isEmpty) Text(textos.museoSinPiezasJugador),
              for (final pieza in expuestas)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: salaFama ? const Color(0xFFD8B65B) :
                          (nivel == 3 ? e.marca : e.lineaFuerte)),
                      color: salaFama ? const Color(0xFF151B28) : e.marcador,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(_icono(sala),
                            color: salaFama ? const Color(0xFFD8B65B) : e.marca,
                            size: nivel == 3 ? 36 : 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pieza.titulo, style: titular(e, tamano: 18).copyWith(
                                  color: salaFama ? Colors.white : null)),
                              Text(pieza.detalle, style: TextStyle(
                                  color: salaFama ? const Color(0xFFCFD4DE) : e.textoTenue)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (nivel == 3 && piezas.length > expuestas.length)
              TextButton(
                onPressed: () => setState(() => _limites[sala] = limite + 30),
                child: Text('${textos.museoPiezasJugador} +30'),
              ),
            const SizedBox(height: 10),
            if (proximo == null) Text(textos.museoCompletoJugador)
            else ...[
              ElevatedButton(
                onPressed: _comprando || p.disponible < proximo
                    ? null : () => _ampliar(sala, nivel + 1),
                child: Text('${nivel == 0 ? textos.museoAbrirJugador : textos.museoAmpliarJugador}'
                    ' · ${_dinero(proximo)}'),
              ),
              if (p.disponible < proximo)
                Text(textos.museoFondosJugador,
                    style: TextStyle(color: e.textoTenue)),
            ],
          ],
        ),
      ),
    );
  }
}

String _dinero(int cantidad) => '\$${conSeparadores(cantidad)}';

String _nombreSala(Textos t, SalaMuseoJugador s) => switch (s) {
  SalaMuseoJugador.campeones => t.museoCampeonesJugador,
  SalaMuseoJugador.premios => t.museoPremiosJugador,
  SalaMuseoJugador.fama => t.museoFamaJugador,
  SalaMuseoJugador.records => t.museoRecordsJugador,
  SalaMuseoJugador.camisetas => t.museoCamisetasJugador,
  SalaMuseoJugador.internacional => t.museoInternacionalJugador,
  SalaMuseoJugador.temporadas => t.museoTemporadasJugador,
  SalaMuseoJugador.inmortalidad => t.museoInmortalidadJugador,
};

IconData _icono(SalaMuseoJugador s) => switch (s) {
  SalaMuseoJugador.campeones => Icons.emoji_events,
  SalaMuseoJugador.premios => Icons.workspace_premium,
  SalaMuseoJugador.fama => Icons.star,
  SalaMuseoJugador.records => Icons.leaderboard,
  SalaMuseoJugador.camisetas => Icons.checkroom,
  SalaMuseoJugador.internacional => Icons.public,
  SalaMuseoJugador.temporadas => Icons.calendar_today,
  SalaMuseoJugador.inmortalidad => Icons.account_balance,
};

typedef _Pieza = ({String titulo, String detalle});

List<_Pieza> _piezas(Textos t, SalaMuseoJugador sala, List<ResumenJugadorGlobal> registros) {
  final r = registros.toList()..sort((a,b) => b.puntos.compareTo(a.puntos));
  String temporada(TemporadaMuseoJugador x) => '${x.equipo} · ${t.temporada} ${x.numero}';
  String numeros(TemporadaMuseoJugador x) =>
      '${conSeparadores(x.puntos)} ${t.ordenPuntos} · '
      '${conSeparadores(x.asistencias)} ${t.ordenAsistencias} · '
      '${conSeparadores(x.rebotes)} ${t.ordenRebotes}';
  switch (sala) {
    case SalaMuseoJugador.campeones:
      return [
        for (final j in r) ...[
          for (final x in j.vitrinaTemporadas) ...[
            if (x.anillo) (titulo: j.apellido, detalle: '${t.campeonatosJugador} · ${temporada(x)}'),
            if (x.copa) (titulo: j.apellido, detalle: '${t.museoCopaJugador} · ${temporada(x)}'),
          ],
          if (j.anillos > j.vitrinaTemporadas.where((x) => x.anillo).length)
            (titulo: j.apellido, detalle: t.anillos(j.anillos - j.vitrinaTemporadas.where((x) => x.anillo).length)),
        ],
      ];
    case SalaMuseoJugador.premios:
      return [
        for (final j in r) ...[
          for (final x in j.vitrinaTemporadas) ...[
            if (x.mvp) (titulo: j.apellido, detalle: '${t.premioMvp} · ${temporada(x)}'),
            if (x.mvpFinales) (titulo: j.apellido, detalle: '${t.premioMvpFinales} · ${temporada(x)}'),
          ],
          if (j.mvp > j.vitrinaTemporadas.where((x) => x.mvp).length)
            (titulo: j.apellido, detalle: '${t.premioMvp} × ${j.mvp - j.vitrinaTemporadas.where((x) => x.mvp).length}'),
          if (j.allStar > 0)
            (titulo: j.apellido, detalle: '${t.allStar} × ${j.allStar}'),
        ],
      ];
    case SalaMuseoJugador.fama:
      return [for (final j in r.where((j) => j.hallDeLaFama))
        (titulo: j.apellido, detalle: '${j.nacionalidad} · ${j.posicion}\n'
          '${conSeparadores(j.puntos)} ${t.ordenPuntos} · ${t.anillos(j.anillos)} · ${t.premioMvp} × ${j.mvp}')];
    case SalaMuseoJugador.records:
      final asistentes = r.toList()..sort((a,b) => b.asistencias.compareTo(a.asistencias));
      final reboteadores = r.toList()..sort((a,b) => b.rebotes.compareTo(a.rebotes));
      return [
        for (var i = 0; i < r.length; i++) ...[
          (titulo: r[i].apellido, detalle: '#${i+1} · ${t.ordenPuntos} · ${conSeparadores(r[i].puntos)}'),
          (titulo: asistentes[i].apellido, detalle: '#${i+1} · ${t.ordenAsistencias} · ${conSeparadores(asistentes[i].asistencias)}'),
          (titulo: reboteadores[i].apellido, detalle: '#${i+1} · ${t.ordenRebotes} · ${conSeparadores(reboteadores[i].rebotes)}'),
        ],
      ];
    case SalaMuseoJugador.camisetas:
      return [
        for (final j in r.where((j) => j.dorsal != null))
          (titulo: '${j.apellido} #${j.dorsal}',
          detalle: '${j.posicion} · ${j.nacionalidad}'),
      ];
    case SalaMuseoJugador.internacional:
      return [
        for (final j in r)
          for (final m in j.vitrinaMedallas)
            (titulo: j.apellido, detalle: '${j.nacionalidad} · '
                '${t.nombreDeTorneo(TorneoSeleccion.values.byName(m.torneo))} ${m.anio} · '
                '${t.nombreDePuesto(PuestoSeleccion.values.byName(m.puesto))}'),
      ];
    case SalaMuseoJugador.temporadas:
      final temporadas = [
        for (final j in r)
          for (final x in j.vitrinaTemporadas)
            (jugador: j, temporada: x),
      ]..sort((a,b) => b.temporada.puntos.compareTo(a.temporada.puntos));
      return [
        for (final p in temporadas)
          (titulo: p.jugador.apellido, detalle: '${temporada(p.temporada)} · ${numeros(p.temporada)}'),
      ];
    case SalaMuseoJugador.inmortalidad:
      return [
        for (final j in r.where((j) => j.hallDeLaFama &&
            (j.anillos >= 5 || j.mvp >= 3 || j.puntos >= 30000)))
          (titulo: j.apellido, detalle: '${t.anillos(j.anillos)} · ${t.premioMvp} × ${j.mvp} · '
              '${conSeparadores(j.puntos)} ${t.ordenPuntos}'),
      ];
  }
}
