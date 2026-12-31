import 'package:material_ui/material_ui.dart';

import '../../domain/clasificacion_leyendas_jugador.dart';
import '../../domain/progreso_global_jugador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import '../../shared/numeros.dart';

String nombreMetricaLeyenda(Textos t, MetricaLeyendaJugador m) => switch (m) {
  MetricaLeyendaJugador.puntos => t.ordenPuntos,
  MetricaLeyendaJugador.asistencias => t.ordenAsistencias,
  MetricaLeyendaJugador.rebotes => t.ordenRebotes,
  MetricaLeyendaJugador.anillos => t.campeonatosJugador,
  MetricaLeyendaJugador.mvp => t.premioMvp,
  MetricaLeyendaJugador.allStar => t.allStar,
  MetricaLeyendaJugador.mejorMedia => t.mejorMediaLabel,
  MetricaLeyendaJugador.temporadas => t.temporadasCompletadasJugador,
  MetricaLeyendaJugador.partidos => t.partidosGaleriaJugador,
  MetricaLeyendaJugador.ganancias => t.ingresosBrutosJugador,
  MetricaLeyendaJugador.patrimonioNeto => t.patrimonioNetoJugador,
  MetricaLeyendaJugador.puntosPorPartido => t.puntosPorPartidoLabel,
  MetricaLeyendaJugador.asistenciasPorPartido => t.asistenciasPorPartidoJugador,
  MetricaLeyendaJugador.rebotesPorPartido => t.rebotesPorPartidoJugador,
  MetricaLeyendaJugador.hallDeLaFama => t.hallOfFame,
};

String valorMetricaLeyenda(Textos t, MetricaLeyendaJugador m, num? valor) {
  if (valor == null) return '—';
  if (m == MetricaLeyendaJugador.hallDeLaFama) return valor > 0 ? t.si : t.no;
  if (m.esMedia) return valor.toStringAsFixed(1);
  if (m.esDinero) return '\$${conSeparadores(valor.toInt())}';
  return conSeparadores(valor.toInt());
}

class CompararLeyendasJugadorScreen extends StatefulWidget {
  const CompararLeyendasJugadorScreen({super.key, required this.leyendas});
  final List<ResumenJugadorGlobal> leyendas;

  @override
  State<CompararLeyendasJugadorScreen> createState() => _CompararLeyendasJugadorScreenState();
}

class _CompararLeyendasJugadorScreenState extends State<CompararLeyendasJugadorScreen> {
  late String _izquierda = widget.leyendas.first.id;
  late String _derecha = widget.leyendas[1].id;

  @override
  void initState() {
    super.initState();
    assert(widget.leyendas.length >= 2);
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final e = Estilo.de(context);
    final a = widget.leyendas.firstWhere((r) => r.id == _izquierda);
    final b = widget.leyendas.firstWhere((r) => r.id == _derecha);
    return Scaffold(
      backgroundColor: e.fondo,
      appBar: BarraNeutraAppBar(titulo: textos.compararLeyendasJugador),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(child: _selector(a, _derecha, (id) => setState(() => _izquierda = id))),
                  const SizedBox(width: 12),
                  Expanded(child: _selector(b, _izquierda, (id) => setState(() => _derecha = id))),
                ],
              ),
              const SizedBox(height: 12),
              PanelCortado(
                fondo: e.panel,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _cabecera(a, e)),
                          const SizedBox(width: 12),
                          Expanded(child: _cabecera(b, e)),
                        ],
                      ),
                      const Divider(),
                      for (final m in MetricaLeyendaJugador.values) ...[
                        Text(nombreMetricaLeyenda(textos, m),
                            style: TextStyle(color: e.textoTenue)),
                        const SizedBox(height: 6),
                        _comparacion(textos, e, m, a, b),
                        const SizedBox(height: 5),
                        const Divider(),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selector(ResumenJugadorGlobal actual, String excluido, ValueChanged<String> elegir) {
    return DropdownButton<String>(
      value: actual.id,
      isExpanded: true,
      items: [
        for (final r in widget.leyendas)
          if (r.id != excluido)
            DropdownMenuItem(
              value: r.id,
              child: Text('${r.apellido}${r.dorsal == null ? "" : " #${r.dorsal}"} · ${conSeparadores(r.puntos)}',
                  overflow: TextOverflow.ellipsis),
            ),
      ],
      onChanged: (id) {
        if (id != null) elegir(id);
      },
    );
  }

  Widget _cabecera(ResumenJugadorGlobal r, Estilo e) => Column(
    children: [
      Text(r.apellido, style: titular(e, tamano: 22), textAlign: TextAlign.center),
      Text('${r.posicion} · ${r.nacionalidad}', style: TextStyle(color: e.textoTenue)),
    ],
  );

  Widget _comparacion(Textos t, Estilo e, MetricaLeyendaJugador m,
      ResumenJugadorGlobal a, ResumenJugadorGlobal b) {
    final ventaja = compararMetricaLeyenda(a,b,m);
    Widget valor(ResumenJugadorGlobal r, bool gana) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: gana ? e.bien.withValues(alpha: 0.12) : e.panelSuave,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: gana ? e.bien : e.lineaFuerte),
        ),
        child: Text(valorMetricaLeyenda(t,m,m.valor(r)),
            textAlign: TextAlign.center,
            style: cifra(e, tamano: 18, color: gana ? e.bien : e.texto)),
      ),
    );
    return Row(
      children: [
        valor(a, ventaja == VentajaLeyenda.izquierda),
        const SizedBox(width: 12),
        valor(b, ventaja == VentajaLeyenda.derecha),
      ],
    );
  }
}
