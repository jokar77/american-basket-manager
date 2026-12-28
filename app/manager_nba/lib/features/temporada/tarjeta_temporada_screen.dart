import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database/app_database.dart';
import '../../domain/equipos_info.dart';
import '../../domain/tarjeta_temporada_repository.dart';
import '../../domain/tipo_premio.dart';
import '../../i18n/textos.dart';
import '../../shared/barra_de_club.dart';
import '../../shared/contraste.dart';
import '../../shared/equipo_logo.dart';
import '../../shared/estilo.dart';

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
  final _claveTarjeta = GlobalKey();
  bool _compartiendo = false;

  Future<void> _compartir(TarjetaDeTemporada datos) async {
    if (_compartiendo) return;
    setState(() => _compartiendo = true);
    final textos = t(context);
    final mensajes = ScaffoldMessenger.of(context);
    try {
      final borde = _claveTarjeta.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final imagen = await borde.toImage(pixelRatio: 3);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      imagen.dispose();
      final resumen = datos.resumen;
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png'),
        ],
        // Donde no se puede compartir una imagen, el navegador la descarga
        // con este nombre.
        fileNameOverrides: const ['mi-temporada.png'],
        text: textos.compartirTemporadaTexto(
          infoDe(widget.equipoUsuario).nombreCompleto,
          resumen.etiquetaTemporada,
          resumen.victorias,
          resumen.derrotas,
        ),
        // El iPad necesita saber de dónde sale el menú de compartir.
        sharePositionOrigin: borde.localToGlobal(Offset.zero) & borde.size,
      ));
    } catch (_) {
      mensajes
          .showSnackBar(SnackBar(content: Text(textos.noSePudoCompartir)));
    } finally {
      if (mounted) setState(() => _compartiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final textos = t(context);
    return Scaffold(
      appBar: barraDeClub(widget.equipoUsuario, textos.tuTemporada),
      body: FutureBuilder<TarjetaDeTemporada>(
        future: _futuro,
        builder: (context, snapshot) {
          final datos = snapshot.data;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: snapshot.hasError
                          ? Text(textos
                              .noSePudoCargarResumen('${snapshot.error}'))
                          : datos == null
                              ? const CircularProgressIndicator()
                              // Encoge si no cabe, pero la imagen sale
                              // siempre al mismo tamaño.
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: RepaintBoundary(
                                    key: _claveTarjeta,
                                    child: TarjetaDeTemporadaVista(
                                      datos: datos,
                                      equipo: widget.equipoUsuario,
                                    ),
                                  ),
                                ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: BotonPrincipal(
                      texto: textos.compartir,
                      icono: Icons.share,
                      color: e.marca,
                      onTap: datos == null || _compartiendo
                          ? null
                          : () => _compartir(datos),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Este sale siempre, aunque la tarjeta falle: es el paso
                  // al verano y no puede dejar la partida atascada.
                  SizedBox(
                    width: double.infinity,
                    child: BotonPerfilado(
                      texto: widget.onContinuar == null
                          ? textos.cerrar
                          : textos.continuar,
                      color: e.texto,
                      onTap: widget.onContinuar ??
                          () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

const _fondo = Color(0xFF0B0F16);
const _dorado = Color(0xFFF2C14E);
const _tenue = Color(0xFFB4BDCB);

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

    TextStyle letra(double tamano, Color color,
            [FontWeight peso = FontWeight.w800]) =>
        TextStyle(
            fontFamily: familiaTitular,
            fontSize: tamano,
            fontWeight: peso,
            height: 1.05,
            color: color);

    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 340,
        decoration: BoxDecoration(
          color: _fondo,
          border: Border.all(
              color: campeon ? _dorado : const Color(0xFF2A3342), width: 3),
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
                            style: letra(14, sobre, FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(mayus(info.nombreCompleto),
                            maxLines: 2, style: letra(25, sobre)),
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
                      style: letra(82, Colors.white)),
                  Text(
                    '${textos.puestoValor(resumen.puestoEnConferencia)} · '
                    '${resumen.conferencia == 'Oeste' ? textos.conferenciaOeste : textos.conferenciaEste}',
                    textAlign: TextAlign.center,
                    style: letra(17, _tenue, FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                  _Linea(
                    icono: campeon
                        ? Icons.emoji_events
                        : Icons.sports_basketball,
                    rotulo: textos.playoffs,
                    valor: textos.resultadoEnPlayoffsTexto(datos.playoffs),
                    destacada: campeon,
                  ),
                  if (datos.ganasteLaCopa)
                    _Linea(
                      icono: Icons.emoji_events_outlined,
                      rotulo: textos.nbaCup,
                      valor: textos.resultadoEnPlayoffsTexto(
                          ResultadoEnPlayoffs.campeon),
                      destacada: true,
                    ),
                  if (anotador != null)
                    _Linea(
                      icono: Icons.local_fire_department,
                      rotulo: textos.maximoAnotadorLabel,
                      valor: '${anotador.nombre} · '
                          '${anotador.puntos.toStringAsFixed(1)}',
                    ),
                  for (final p in datos.premios)
                    _Linea(
                      icono: Icons.star,
                      rotulo: _nombrePremio(textos, p.premio),
                      valor: p.jugador,
                    ),
                  const SizedBox(height: 10),
                  Text('AMERICAN BASKET MANAGER',
                      style: letra(13, _tenue, FontWeight.w600)
                          .copyWith(letterSpacing: 3)),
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

class _Linea extends StatelessWidget {
  final IconData icono;
  final String rotulo;
  final String valor;
  final bool destacada;

  const _Linea({
    required this.icono,
    required this.rotulo,
    required this.valor,
    this.destacada = false,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        color: const Color(0xFF161D29),
        child: Row(
          children: [
            Icon(icono, size: 22, color: destacada ? _dorado : _tenue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mayus(rotulo),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: _tenue)),
                  Text(valor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: familiaTitular,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          color: destacada ? _dorado : Colors.white)),
                ],
              ),
            ),
          ],
        ),
      );
}
