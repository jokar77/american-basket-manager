import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database/app_database.dart';
import '../../domain/equipos_info.dart';
import '../../domain/legado_gestion_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/barra_de_club.dart';
import '../../shared/equipo_logo.dart';
import '../../shared/estilo.dart';

class LegadoGestionScreen extends StatefulWidget {
  final AppDatabase db;
  final String equipo;

  const LegadoGestionScreen({super.key, required this.db, required this.equipo});

  @override
  State<LegadoGestionScreen> createState() => _LegadoGestionScreenState();
}

class _LegadoGestionScreenState extends State<LegadoGestionScreen> {
  late final _datos = leerLegadoGestion(widget.db);
  final _clave = GlobalKey();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }
  bool _compartiendo = false;

  Future<void> _compartir() async {
    if (_compartiendo) return;
    setState(() => _compartiendo = true);
    final mensajes = ScaffoldMessenger.of(context);
    final textos = t(context);
    try {
      if (_scroll.hasClients && _scroll.offset > 0) {
        await _scroll.animateTo(0, duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut);
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) return;
      final borde = _clave.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final imagen = await borde.toImage(pixelRatio: 3);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      imagen.dispose();
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png')],
        fileNameOverrides: const ['mi-legado.png'],
        text: 'American Basket Manager · ${textos.resumenFinalGestion}',
        sharePositionOrigin: borde.localToGlobal(Offset.zero) & borde.size,
      ));
    } catch (_) {
      mensajes.showSnackBar(SnackBar(content: Text(textos.noSePudoCompartir)));
    } finally {
      if (mounted) setState(() => _compartiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final e = Estilo.de(context);
    return Scaffold(
      appBar: barraDeClub(widget.equipo, textos.resumenFinalGestion),
      body: FutureBuilder<LegadoGestion>(
        future: _datos,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(textos.noSePudoCargarResumen('${snap.error}')));
          }
          final datos = snap.data;
          if (datos == null) return const Center(child: CircularProgressIndicator());
          final categorias = {
            CategoriaLegado.partidos: textos.columnaPJ,
            CategoriaLegado.puntos: textos.columnaPts,
            CategoriaLegado.asistencias: textos.columnaAst,
            CategoriaLegado.rebotes: textos.columnaReb,
          };
          return SafeArea(child: Column(children: [
            Expanded(child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(14),
              children: [
                Text(textos.carreraRetiradaTitulo,
                  style: titular(e, tamano: 22), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(textos.retiroPorLimite(limiteTemporadasGestion),
                  textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Center(child: FittedBox(fit: BoxFit.scaleDown,
                  child: RepaintBoundary(key: _clave,
                    child: TarjetaLegadoGestion(datos: datos, equipo: widget.equipo)))),
                const SizedBox(height: 10),
                Text(textos.legadoRegistroAviso,
                  style: TextStyle(color: e.textoTenue)),
                const SizedBox(height: 12),
                for (final categoria in categorias.entries) Card(
                  child: Padding(padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('TOP 5 · ${categoria.value}', style: rotulo(e)),
                      for (final (i, jugador) in datos.top(categoria.key).indexed)
                        Row(children: [
                          SizedBox(width: 26, child: Text('${i + 1}')),
                          Expanded(child: Text(jugador.nombre)),
                          Text('${jugador.total(categoria.key)}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        ]),
                    ])),
                ),
              ],
            )),
            Padding(padding: const EdgeInsets.all(14),
              child: SizedBox(width: double.infinity, child: BotonPrincipal(
                texto: textos.compartir, icono: Icons.share,
                color: e.marca, onTap: _compartiendo ? null : _compartir))),
          ]));
        },
      ),
    );
  }
}

class TarjetaLegadoGestion extends StatelessWidget {
  final LegadoGestion datos;
  final String equipo;
  const TarjetaLegadoGestion({super.key, required this.datos, required this.equipo});

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    const dorado = Color(0xFFF2C14E);
    const tenue = Color(0xFFB4BDCB);
    TextStyle letra(double size, [Color color = Colors.white]) => TextStyle(
      fontFamily: familiaTitular, fontSize: size, color: color,
      fontWeight: FontWeight.w800);
    final anotador = datos.top(CategoriaLegado.puntos).firstOrNull;
    final club = infoDe(equipo);
    final total = datos.victorias + datos.derrotas;
    final pct = total == 0 ? 0 : (100 * datos.victorias / total).round();
    return MediaQuery.withNoTextScaling(child: Container(
      width: 340,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0B0F16),
        border: Border.all(color: datos.titulos > 0 ? dorado : club.colorPrimario, width: 3)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('AMERICAN BASKET MANAGER', style: letra(13, dorado)),
        const SizedBox(height: 12),
        if (datos.nombreEntrenador == null)
          EquipoLogo(codigoEquipo: equipo, tamano: 48)
        else
          const Icon(Icons.sports_basketball, size: 40, color: dorado),
        Text(datos.nombreEntrenador ?? club.nombreCompleto,
          textAlign: TextAlign.center, style: letra(26)),
        Text(textos.legadoTemporadas(datos.temporadas), style: letra(15, tenue)),
        if (datos.nombreEntrenador == null)
          Text(textos.legadoPlantilla(datos.jugadores.length), style: letra(14, tenue)),
        if (datos.nombreEntrenador != null && datos.equipos.isNotEmpty)
          Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 4,
            children: [for (final codigo in datos.equipos)
              EquipoLogo(codigoEquipo: codigo, tamano: 25)]),
        const SizedBox(height: 10),
        Text('${datos.victorias}-${datos.derrotas}', style: letra(56)),
        Text(textos.partidosJugadosVictoriasPct(total, pct), style: letra(13, tenue)),
        const Divider(color: tenue),
        Text(textos.legadoTrofeos(datos.titulos, datos.copas), style: letra(18, dorado)),
        Text('${textos.mejorRachaLabel}: ${datos.mejorRacha}', style: letra(15)),
        if (anotador != null) ...[
          const SizedBox(height: 12),
          Text(textos.maximoAnotadorLabel, style: letra(12, tenue)),
          Text(anotador.nombre, textAlign: TextAlign.center, style: letra(19)),
          Text('${anotador.puntos} ${textos.columnaPts}', style: letra(17, dorado)),
        ],
      ]),
    ));
  }
}
