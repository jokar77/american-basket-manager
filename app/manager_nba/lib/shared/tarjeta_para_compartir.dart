import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../i18n/textos.dart';
import 'estilo.dart';

/// Una tarjeta con su botón de compartirla como imagen. La usan la
/// temporada de Franquicia y la carrera del Modo Jugador.
class PantallaDeTarjeta extends StatefulWidget {
  final PreferredSizeWidget barra;

  /// La imagen que se manda. Null mientras se carga.
  final Widget? tarjeta;

  /// Si no se pudo cargar, lo que se enseña en su lugar.
  final String? error;

  /// El mensaje que acompaña a la imagen.
  final String mensaje;

  /// Donde no se puede compartir una imagen, el navegador la descarga con
  /// este nombre.
  final String nombreDeArchivo;
  final Color? colorDelBoton;

  /// Lo que hace el botón de seguir. Sin él, la pantalla solo se cierra.
  final VoidCallback? onContinuar;

  const PantallaDeTarjeta({
    super.key,
    required this.barra,
    required this.tarjeta,
    required this.mensaje,
    required this.nombreDeArchivo,
    this.error,
    this.colorDelBoton,
    this.onContinuar,
  });

  @override
  State<PantallaDeTarjeta> createState() => _PantallaDeTarjetaState();
}

class _PantallaDeTarjetaState extends State<PantallaDeTarjeta> {
  final _claveTarjeta = GlobalKey();
  bool _compartiendo = false;

  Future<void> _compartir() async {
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
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png'),
        ],
        fileNameOverrides: [widget.nombreDeArchivo],
        text: widget.mensaje,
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
    final tarjeta = widget.tarjeta;
    return Scaffold(
      appBar: widget.barra,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: widget.error != null
                      ? Text(widget.error!)
                      : tarjeta == null
                          ? const CircularProgressIndicator()
                          // Encoge si no cabe, pero la imagen sale siempre
                          // al mismo tamaño.
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: RepaintBoundary(
                                key: _claveTarjeta,
                                child: tarjeta,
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
                  color: widget.colorDelBoton ?? e.marca,
                  onTap: tarjeta == null || _compartiendo ? null : _compartir,
                ),
              ),
              const SizedBox(height: 10),
              // Este sale siempre, aunque la tarjeta falle: en Franquicia es
              // el paso al verano y no puede dejar la partida atascada.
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
      ),
    );
  }
}

// Colores fijos: es una imagen para mandar, así que no cambia con el modo
// oscuro.
const fondoDeTarjeta = Color(0xFF0B0F16);
const bordeDeTarjeta = Color(0xFF2A3342);
const doradoDeTarjeta = Color(0xFFF2C14E);
const tenueDeTarjeta = Color(0xFFB4BDCB);

TextStyle letraDeTarjeta(double tamano, Color color,
        [FontWeight peso = FontWeight.w800]) =>
    TextStyle(
        fontFamily: familiaTitular,
        fontSize: tamano,
        fontWeight: peso,
        height: 1.05,
        color: color);

/// El nombre del juego, al pie de la imagen.
class FirmaDeTarjeta extends StatelessWidget {
  const FirmaDeTarjeta({super.key});

  @override
  Widget build(BuildContext context) => Text('AMERICAN BASKET MANAGER',
      style: letraDeTarjeta(13, tenueDeTarjeta, FontWeight.w600)
          .copyWith(letterSpacing: 3));
}

class LineaDeTarjeta extends StatelessWidget {
  final IconData icono;
  final String? rotulo;
  final String valor;
  final bool destacada;

  const LineaDeTarjeta({
    super.key,
    required this.icono,
    this.rotulo,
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
            Icon(icono, size: 22, color: destacada ? doradoDeTarjeta : tenueDeTarjeta),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (rotulo != null)
                    Text(mayus(rotulo!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: tenueDeTarjeta)),
                  Text(valor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: familiaTitular,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          color: destacada ? doradoDeTarjeta : Colors.white)),
                ],
              ),
            ),
          ],
        ),
      );
}
