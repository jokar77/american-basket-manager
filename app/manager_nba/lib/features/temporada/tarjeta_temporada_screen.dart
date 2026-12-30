import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/equipos_info.dart';
import '../../domain/tarjeta_temporada_repository.dart';
import '../../domain/tipo_premio.dart';
import '../../i18n/textos.dart';
import '../../shared/barra_de_club.dart';
import '../../shared/contraste.dart';
import '../../shared/equipo_logo.dart';
import '../../shared/estilo.dart';
import '../../shared/tarjeta_para_compartir.dart';

/// Tu temporada en una imagen, con el botón de compartirla. Sale al acabar
/// el año, después de todos los avisos y antes de que empiece el verano;
/// también se abre desde el resumen de la temporada.
class TarjetaTemporadaScreen extends StatefulWidget {
  final AppDatabase db;
  final String equipoUsuario;

  /// Lo que hace el botón de seguir. Sin él, la pantalla solo se cierra.
  final VoidCallback? onContinuar;

  const TarjetaTemporadaScreen({
    super.key,
    required this.db,
    required this.equipoUsuario,
    this.onContinuar,
  });

  @override
  State<TarjetaTemporadaScreen> createState() => _TarjetaTemporadaScreenState();
}

class _TarjetaTemporadaScreenState extends State<TarjetaTemporadaScreen> {
  late final Future<TarjetaDeTemporada> _futuro =
      leerTarjetaDeTemporada(widget.db, widget.equipoUsuario);

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    return FutureBuilder<TarjetaDeTemporada>(
      future: _futuro,
      builder: (context, snapshot) {
        final datos = snapshot.data;
        return PantallaDeTarjeta(
          barra: barraDeClub(widget.equipoUsuario, textos.tuTemporada),
          tarjeta: datos == null
              ? null
              : TarjetaDeTemporadaVista(
                  datos: datos, equipo: widget.equipoUsuario),
          error: snapshot.hasError
              ? textos.noSePudoCargarResumen('${snapshot.error}')
              : null,
          mensaje: datos == null
              ? ''
              : textos.compartirTemporadaTexto(
                  infoDe(widget.equipoUsuario).nombreCompleto,
                  datos.resumen.etiquetaTemporada,
                  datos.resumen.victorias,
                  datos.resumen.derrotas,
                ),
          nombreDeArchivo: 'mi-temporada.png',
          onContinuar: widget.onContinuar,
        );
      },
    );
  }
}

/// La tarjeta en sí. Colores y tamaño fijos: es una imagen para mandar, así
/// que no cambia con el modo oscuro ni con la letra grande del móvil.
class TarjetaDeTemporadaVista extends StatelessWidget {
  final TarjetaDeTemporada datos;
  final String equipo;

  const TarjetaDeTemporadaVista({
    super.key,
    required this.datos,
    required this.equipo,
  });

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final info = infoDe(equipo);
    final sobre = textoSobre(info.colorPrimario);
    final resumen = datos.resumen;
    final campeon = datos.playoffs == ResultadoEnPlayoffs.campeon;
    final anotador = datos.maximoAnotador;

    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 340,
        decoration: BoxDecoration(
          color: fondoDeTarjeta,
          border: Border.all(
              color: campeon ? doradoDeTarjeta : bordeDeTarjeta, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: info.colorPrimario,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  EquipoLogo(codigoEquipo: equipo, tamano: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            mayus(textos.temporadaConEtiqueta(
                                resumen.etiquetaTemporada)),
                            style: letraDeTarjeta(14, sobre, FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(mayus(info.nombreCompleto),
                            maxLines: 2, style: letraDeTarjeta(25, sobre)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: Column(
                children: [
                  Text('${resumen.victorias}-${resumen.derrotas}',
                      style: letraDeTarjeta(82, Colors.white)),
                  Text(
                    '${textos.puestoValor(resumen.puestoEnConferencia)} · '
                    '${resumen.conferencia == 'Oeste' ? textos.conferenciaOeste : textos.conferenciaEste}',
                    textAlign: TextAlign.center,
                    style: letraDeTarjeta(17, tenueDeTarjeta, FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                  LineaDeTarjeta(
                    icono: campeon
                        ? Icons.emoji_events
                        : Icons.sports_basketball,
                    rotulo: textos.playoffs,
                    valor: textos.resultadoEnPlayoffsTexto(datos.playoffs),
                    destacada: campeon,
                  ),
                  if (datos.ganasteLaCopa)
                    LineaDeTarjeta(
                      icono: Icons.emoji_events_outlined,
                      rotulo: textos.nbaCup,
                      valor: textos.resultadoEnPlayoffsTexto(
                          ResultadoEnPlayoffs.campeon),
                      destacada: true,
                    ),
                  if (anotador != null)
                    LineaDeTarjeta(
                      icono: Icons.local_fire_department,
                      rotulo: textos.maximoAnotadorLabel,
                      valor: '${anotador.nombre} · '
                          '${anotador.puntos.toStringAsFixed(1)}',
                    ),
                  for (final p in datos.premios)
                    LineaDeTarjeta(
                      icono: Icons.star,
                      rotulo: _nombrePremio(textos, p.premio),
                      valor: p.jugador,
                    ),
                  const SizedBox(height: 10),
                  const FirmaDeTarjeta(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _nombrePremio(Textos textos, TipoPremio premio) =>
      switch (premio) {
        TipoPremio.mvp => textos.premioMvp,
        TipoPremio.mejorDefensor => textos.premioMejorDefensor,
        TipoPremio.rookieDelAno => textos.premioRookieDelAno,
        _ => textos.premioMasMejorado,
      };
}
