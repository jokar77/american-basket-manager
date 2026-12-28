import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database/app_database.dart';
import '../domain/equipos_info.dart';
import '../domain/momentos_de_playoffs.dart';
import '../i18n/textos.dart';
import 'confeti.dart';
import 'contraste.dart';
import 'equipo_logo.dart';
import 'estilo.dart';

/// Un momento de los que se recuerdan (una elección del draft, una serie
/// ganada, una eliminación), con los colores de [equipo]. Los buenos llevan
/// confeti; los malos, la cabecera apagada.
///
/// El campeón tiene el suyo: ver `campeon_dialog.dart`.
Future<void> mostrarMomento(
  BuildContext context, {
  required String equipo,
  required String titulo,
  required String texto,
  bool bueno = true,
  Widget? detalle,
}) async {
  unawaited(
      bueno ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact());
  final info = infoDe(equipo);
  await showDialog<void>(
    context: context,
    builder: (context) {
      final fondo = bueno
          ? info.colorPrimario
          : Color.lerp(info.colorPrimario, const Color(0xFF15181D), 0.75)!;
      return Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      color: fondo,
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
                      child: Column(
                        children: [
                          EquipoLogo(codigoEquipo: equipo, tamano: 64),
                          const SizedBox(height: 16),
                          Text(
                            mayus(titulo),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: familiaTitular,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                              color: textoSobre(fondo),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                      child: Column(
                        children: [
                          if (detalle != null) ...[
                            detalle,
                            const SizedBox(height: 14),
                          ],
                          Text(texto,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 15)),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: BotonDialogoPrincipal(
                              texto: t(context).continuar,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (bueno)
                Positioned.fill(
                  child: LluviaDeConfeti(
                      colores: [info.colorPrimario, info.colorSecundario]),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Si entre [antes] y [despues] se ha decidido una serie tuya, lo cuenta.
Future<void> contarMomentoDePlayoffs(
  BuildContext context, {
  required List<Serie> antes,
  required List<Serie> despues,
  required String equipo,
}) async {
  final m = momentoDePlayoffs(antes, despues, equipo);
  if (m == null) return;
  final s = m.serie;
  final textos = t(context).momento(m.momento);
  await mostrarMomento(
    context,
    equipo: equipo,
    titulo: textos.titulo,
    texto: textos.texto,
    bueno: m.momento.bueno,
    detalle: s.victoriasNecesarias == 1
        ? null
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EquipoLogo(codigoEquipo: s.equipoA, tamano: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text('${s.victoriasA} - ${s.victoriasB}',
                    style: cifra(Estilo.de(context), tamano: 30)),
              ),
              EquipoLogo(codigoEquipo: s.equipoB, tamano: 32),
            ],
          ),
  );
}
