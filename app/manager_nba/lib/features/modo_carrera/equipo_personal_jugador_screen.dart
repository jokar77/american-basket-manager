import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/equipo_personal_jugador_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import '../../shared/numeros.dart';

/// Una decisión opcional antes de la tanda, nunca una ventana obligatoria.
class EquipoPersonalJugadorScreen extends StatefulWidget {
  const EquipoPersonalJugadorScreen({super.key, required this.db});
  final AppDatabase db;

  @override
  State<EquipoPersonalJugadorScreen> createState() => _EquipoPersonalJugadorScreenState();
}

class _EquipoPersonalJugadorScreenState extends State<EquipoPersonalJugadorScreen> {
  late Future<FinanzasCarreraJugador> _datos = leerFinanzasCarreraJugador(widget.db);
  bool _procesando = false;

  Future<void> _reservar(FinanzasCarreraJugador f, EspecialistaJugador e) async {
    if (_procesando) return;
    final textos = t(context);
    setState(() => _procesando = true);
    try {
      final si = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_nombre(textos, e)),
          content: Text('${textos.temporada} ${f.temporadaSiguiente} · ${_dinero(e.coste)}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(textos.cancelar)),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(textos.aceptar)),
          ],
        ),
      );
      if (si != true || !mounted) return;
      final resultado = await reservarEspecialistaJugador(widget.db, f.temporadaSiguiente, e);
      if (!mounted) return;
      if (resultado == ResultadoReservaPersonal.sinFondos) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(textos.museoFondosJugador)));
      }
      setState(() => _datos = leerFinanzasCarreraJugador(widget.db));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(textos.noSePudoCargarResumen(error.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _cancelar(FinanzasCarreraJugador f) async {
    if (_procesando) return;
    final textos = t(context);
    setState(() => _procesando = true);
    try {
      await cancelarEspecialistaJugador(widget.db, f.temporadaSiguiente);
      if (mounted) setState(() => _datos = leerFinanzasCarreraJugador(widget.db));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(textos.noSePudoCargarResumen(error.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    return Scaffold(
      backgroundColor: estilo.fondo,
      appBar: BarraNeutraAppBar(titulo: textos.equipoPersonalJugador),
      body: FutureBuilder<FinanzasCarreraJugador>(
        future: _datos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(textos.noSePudoCargarResumen(snapshot.error.toString())));
          }
          final f = snapshot.data;
          if (f == null) return const Center(child: CircularProgressIndicator());
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  PanelCortado(
                    fondo: estilo.panel,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(textos.saldoCarreraJugador, style: TextStyle(color: estilo.textoTenue)),
                          Text(_dinero(f.disponible), style: cifra(estilo, tamano: 27)),
                          const SizedBox(height: 12),
                          _linea(textos.ingresosBrutosJugador, f.ingresos - f.primasSeleccion),
                          _linea(textos.primasSeleccionJugador, f.primasSeleccion),
                          _linea(textos.gastosPersonalJugador, f.gastado),
                          if (f.costeReserva > 0) _linea(textos.reservaPersonalJugador, f.costeReserva),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('${textos.temporada} ${f.temporadaSiguiente}', style: titular(estilo, tamano: 22)),
                  Text(textos.equipoPersonalDetalleJugador, style: TextStyle(color: estilo.textoTenue)),
                  const SizedBox(height: 12),
                  for (final e in EspecialistaJugador.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _tarjeta(context, f, e),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tarjeta(BuildContext context, FinanzasCarreraJugador f, EspecialistaJugador e) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    final reservado = f.reserva == e;
    final contratable = f.puedeContratar && f.reserva == null && f.disponible >= e.coste;
    return PanelCortado(
      fondo: estilo.panel,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_icono(e), size: 28, color: reservado ? estilo.bien : estilo.marca),
                const SizedBox(width: 10),
                Expanded(child: Text(_nombre(textos, e), style: titular(estilo, tamano: 20))),
                Text(_dinero(e.coste), style: cifra(estilo, tamano: 17)),
              ],
            ),
            const SizedBox(height: 8),
            Text(_detalle(textos, e)),
            const SizedBox(height: 8),
            if (reservado) ...[
              Text(textos.reservadoJugador, style: TextStyle(color: estilo.bien)),
              TextButton(
                onPressed: _procesando ? null : () => _cancelar(f),
                child: Text(textos.cancelarReservaJugador),
              ),
            ] else ...[
              if (f.reserva == null && f.disponible < e.coste)
                Text(textos.museoFondosJugador, style: TextStyle(color: estilo.textoTenue)),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: !_procesando && contratable ? () => _reservar(f, e) : null,
                  child: Text(textos.contratarJugador),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _linea(String label, int valor) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(children: [
      Expanded(child: Text(label)),
      Text(_dinero(valor)),
    ]),
  );
}

String _dinero(int cantidad) => '\$${conSeparadores(cantidad)}';

String _nombre(Textos t, EspecialistaJugador e) => switch (e) {
  EspecialistaJugador.fisioterapia => t.fisioterapiaJugador,
  EspecialistaJugador.preparacion => t.preparacionJugador,
  EspecialistaJugador.representacion => t.representacionJugador,
};

String _detalle(Textos t, EspecialistaJugador e) => switch (e) {
  EspecialistaJugador.fisioterapia => t.fisioterapiaDetalleJugador,
  EspecialistaJugador.preparacion => t.preparacionDetalleJugador,
  EspecialistaJugador.representacion => t.representacionDetalleJugador,
};

IconData _icono(EspecialistaJugador e) => switch (e) {
  EspecialistaJugador.fisioterapia => Icons.medical_services,
  EspecialistaJugador.preparacion => Icons.fitness_center,
  EspecialistaJugador.representacion => Icons.business_center,
};
