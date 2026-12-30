import 'package:material_ui/material_ui.dart';

import '../../domain/equipos_info.dart';
import '../../domain/retiro_repository.dart';
import '../../domain/tipo_premio.dart';
import '../../i18n/textos.dart';
import '../../shared/barra_de_club.dart';
import '../../shared/contraste.dart';
import '../../shared/equipo_logo.dart';
import '../../shared/estilo.dart';
import '../../shared/tarjeta_para_compartir.dart';

/// Abre la carrera terminada en una imagen para retar a quien la reciba.
/// Sale sola al retirarte y se puede volver a abrir desde el resumen.
/// [datos] tiene que traer al menos una temporada jugada.
Future<void> abrirTarjetaDeCarrera(BuildContext context, DatosDeRetiro datos) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => TarjetaCarreraScreen(datos: datos)));

class TarjetaCarreraScreen extends StatelessWidget {
  final DatosDeRetiro datos;

  const TarjetaCarreraScreen({super.key, required this.datos});

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final carrera = datos.carrera;
    return PantallaDeTarjeta(
      barra: barraDeClub(datos.equipoDeSuVida!, textos.tuCarrera),
      tarjeta: TarjetaDeCarreraVista(datos: datos),
      mensaje: textos.compartirCarreraTexto(
        datos.estado.apellido,
        carrera.mejorMedia,
        carrera.temporadas,
        carrera.puntosPorPartido.toStringAsFixed(1),
      ),
      nombreDeArchivo: 'mi-carrera.png',
      colorDelBoton: colorModoCarrera,
    );
  }
}

/// Los trofeos que caben en la tarjeta sin que se haga eterna.
const _maximoDeTrofeos = 6;

/// La tarjeta en sí, a tamaño fijo como la de la temporada.
class TarjetaDeCarreraVista extends StatelessWidget {
  final DatosDeRetiro datos;

  const TarjetaDeCarreraVista({super.key, required this.datos});

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estado = datos.estado;
    final carrera = datos.carrera;
    final equipo = datos.equipoDeSuVida!;
    final info = infoDe(equipo);
    final sobre = textoSobre(info.colorPrimario);

    // De más a menos: si no caben todos, se caen los últimos.
    final trofeos = [
      if (datos.enHallDeLaFama)
        (Icons.account_balance, textos.entraEnHallDeLaFamaMensaje, true),
      if (carrera.anillos.isNotEmpty)
        (Icons.emoji_events, textos.anillos(carrera.anillos.length), true),
      if (carrera.copas.isNotEmpty)
        (
          Icons.emoji_events_outlined,
          textos.copasGanadas(carrera.copas.length, textos.nbaCup),
          true
        ),
      for (final (premio, icono, nombre) in [
        (TipoPremio.mvp, Icons.star, textos.premioMvp),
        (
          TipoPremio.mvpFinales,
          Icons.workspace_premium,
          textos.premioMvpFinales
        ),
        (TipoPremio.mejorDefensor, Icons.shield, textos.premioMejorDefensor),
        (TipoPremio.primerQuinteto, Icons.looks_one, textos.premioPrimerQuinteto),
        (TipoPremio.allStar, Icons.people, textos.allStar),
        (TipoPremio.rookieDelAno, Icons.star_outline, textos.premioRookieDelAno),
      ])
        if (carrera.vecesGano(premio) case final veces when veces > 0)
          (icono, veces > 1 ? '$nombre ×$veces' : nombre, false),
    ];

    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 340,
        decoration: BoxDecoration(
          color: fondoDeTarjeta,
          border: Border.all(
              color: datos.enHallDeLaFama ? doradoDeTarjeta : bordeDeTarjeta,
              width: 3),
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
                        Text('#${estado.dorsal} · ${estado.posicion}',
                            style: letraDeTarjeta(14, sobre, FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(mayus(estado.apellido),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: letraDeTarjeta(27, sobre)),
                        const SizedBox(height: 2),
                        Text(textos.nombreDeVeredicto(datos.veredicto),
                            style: letraDeTarjeta(15, sobre, FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                children: [
                  Text('${carrera.mejorMedia}',
                      style: letraDeTarjeta(82, Colors.white)),
                  Text(mayus(textos.mejorMediaLabel),
                      style: letraDeTarjeta(
                          15, tenueDeTarjeta, FontWeight.w600)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final (rotulo, valor) in [
                        ('PTS', carrera.puntosPorPartido),
                        ('AST', carrera.asistenciasPorPartido),
                        ('REB', carrera.rebotesPorPartido),
                      ])
                        Expanded(
                          child: Column(
                            children: [
                              Text(valor.toStringAsFixed(1),
                                  style: letraDeTarjeta(30, Colors.white)),
                              Text(rotulo,
                                  style: letraDeTarjeta(
                                      13, tenueDeTarjeta, FontWeight.w600)),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    textos.temporadasYPartidos(
                        carrera.temporadas, carrera.partidos),
                    textAlign: TextAlign.center,
                    style:
                        letraDeTarjeta(16, tenueDeTarjeta, FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  for (final (icono, texto, destacada)
                      in trofeos.take(_maximoDeTrofeos))
                    LineaDeTarjeta(
                        icono: icono, valor: texto, destacada: destacada),
                  const SizedBox(height: 6),
                  Text(mayus(textos.puedesSuperarme),
                      textAlign: TextAlign.center,
                      style: letraDeTarjeta(28, doradoDeTarjeta)),
                  const SizedBox(height: 12),
                  const FirmaDeTarjeta(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
