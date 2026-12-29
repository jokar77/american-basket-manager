import 'package:material_ui/material_ui.dart';

import '../../i18n/textos.dart';
import '../../shared/barra_de_club.dart';
import '../../shared/estilo.dart';
import '../../shared/ficha_jugador.dart';
import '../../data/database/app_database.dart';
import '../../domain/contratos_repository.dart';
import '../../domain/posiciones.dart';
import '../../domain/salarios.dart';
import 'dialogo_de_oferta.dart';
import 'dinero_disponible.dart';

/// Los contratos de tu equipo que se acaban. Por cada uno se puede ofrecer
/// sueldo y años; el jugador acepta o no según lo que pida, y cada negativa
/// le deja peor predispuesto. A la tercera se acabó la negociación y se va
/// a la agencia libre.
class RenovacionesScreen extends StatefulWidget {
  final AppDatabase db;
  final String equipoUsuario;
  final VoidCallback onContinuar;

  const RenovacionesScreen({
    super.key,
    required this.db,
    required this.equipoUsuario,
    required this.onContinuar,
  });

  @override
  State<RenovacionesScreen> createState() => _RenovacionesScreenState();
}

class _RenovacionesScreenState extends State<RenovacionesScreen> {
  List<Jugador> _vencen = [];
  int _espacio = 0;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _recargar();
  }

  Future<void> _recargar() async {
    final vencen = await contratosQueVencen(widget.db, widget.equipoUsuario);
    final espacio = await espacioSalarial(widget.db, widget.equipoUsuario);
    if (!mounted) return;
    setState(() {
      _vencen = vencen;
      _espacio = espacio;
      _cargando = false;
    });
  }

  Future<void> _negociar(Jugador jugador) async {
    final respuesta = await showDialog<RespuestaOferta>(
      context: context,
      builder: (context) => DialogoDeOferta<RespuestaOferta>(
        jugador: jugador,
        pide: valorDeMercado(jugador),
        onOfrecer: (salario, anios) => ofrecerRenovacion(widget.db, jugador.id,
            salario: salario, anios: anios),
      ),
    );
    if (respuesta == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(respuesta.mensaje)));
    await _recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraDeClub(widget.equipoUsuario, t(context).tituloRenovaciones,
          conVolver: false),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: DineroDisponible(espacio: _espacio),
                ),
                Expanded(
                  child: _vencen.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              t(context).ningunContratoSeAcaba,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(12),
                          children: _vencen
                              .map((j) => _FilaRenovacion(
                                    jugador: j,
                                    onNegociar: () => _negociar(j),
                                  ))
                              .toList(),
                        ),
                ),
              ],
            ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: widget.onContinuar,
            child: Text(_vencen.isEmpty
                ? t(context).continuar
                : t(context).continuarConNAgenciaLibre(_vencen.length)),
          ),
        ),
      ),
    );
  }
}

class _FilaRenovacion extends StatelessWidget {
  final Jugador jugador;
  final VoidCallback onNegociar;

  const _FilaRenovacion({required this.jugador, required this.onNegociar});

  @override
  Widget build(BuildContext context) {
    final pide = valorDeMercado(jugador);
    final ofertasRestantes = maxOfertasDeRenovacion - jugador.ofertasRechazadas;
    final sinOfertas = ofertasRestantes <= 0;

    final e = Estilo.de(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilaDeJugador(
        media: jugador.media,
        nombre: jugador.nombreFicticio,
        detalle: '${etiquetaPosicion(jugador)} · '
            '${t(context).edadJugador(jugador.edad)}',
        apagado: sinOfertas,
        onTap: sinOfertas ? null : onNegociar,
        accesorio: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Lo que cobra ahora y lo que pide, uno encima del otro: la
            // decisión es la diferencia entre esos dos números.
            Text(formatearSalario(jugador.salario),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: e.textoTenue)),
            Text(formatearSalario(pide),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: cifra(e, tamano: 17)),
            const SizedBox(height: 5),
            if (sinOfertas)
              Text(t(context).seAcaboLaNegociacion,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: e.mal))
            else
              BotonPrincipal(
                texto: t(context).ofrecerConN(ofertasRestantes),
                color: e.marca,
                alto: 34,
                onTap: onNegociar,
              ),
          ],
        ),
      ),
    );
  }
}
