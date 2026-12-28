import 'package:material_ui/material_ui.dart';

import '../../i18n/textos.dart';
import '../../shared/estilo.dart';import 'package:sim_engine/sim_engine.dart' as sim;

import '../../data/database/app_database.dart';
import '../../domain/boxscores_serie_repository.dart';
import 'boxscore_screen.dart';
import 'panel_por_que.dart';

/// Abre las estadísticas de una serie ya empezada (playoffs o NBA Cup): si
/// solo tiene un partido jugado (siempre el caso en la Cup, al ser
/// partidos únicos), va directa al boxscore; si tiene varios (una serie de
/// playoffs al mejor de 7), muestra antes una lista para elegir cuál.
Future<void> abrirEstadisticasDeSerie(
  BuildContext context,
  AppDatabase db, {
  required String origen,
  required int serieId,
  required String equipoUsuario,
}) async {
  final boxscores =
      await leerBoxscoresDeSerie(db, origen: origen, serieId: serieId);
  if (boxscores.isEmpty || !context.mounted) return;

  if (boxscores.length == 1) {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => BoxscoreScreen(
          boxscore: boxscores.first, equipoUsuario: equipoUsuario),
    ));
    return;
  }

  await Navigator.of(context).push(MaterialPageRoute(
    builder: (context) => SerieBoxscoresScreen(
        boxscores: boxscores, equipoUsuario: equipoUsuario),
  ));
}

/// Lista de los partidos jugados de una serie al mejor de 7, cada uno
/// tocable para ver su boxscore completo.
class SerieBoxscoresScreen extends StatelessWidget {
  final List<sim.Boxscore> boxscores;

  final String equipoUsuario;

  const SerieBoxscoresScreen(
      {super.key, required this.boxscores, required this.equipoUsuario});

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);

    return Scaffold(
      backgroundColor: e.fondo,
      appBar: BarraNeutraAppBar(titulo: t(context).tituloPartidosDeLaSerie),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: boxscores.length + 1,
        itemBuilder: (context, i) {
          // Lo que ha pesado en toda la serie, al final de los partidos.
          if (i == boxscores.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: PanelPorQue(equipo: equipoUsuario, partidos: boxscores),
            );
          }
          final b = boxscores[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: PanelCortado(
              fondo: e.panelSuave,
              corte: 10,
              borde: Border.all(color: e.linea),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => BoxscoreScreen(
                        boxscore: b, equipoUsuario: equipoUsuario),
                  )),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            mayus(t(context).partidoNMarcador(
                                i + 1,
                                b.equipoLocal,
                                b.marcadorLocal,
                                b.marcadorVisitante,
                                b.equipoVisitante)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: titular(e, tamano: 15),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.chevron_right,
                            size: 18, color: e.textoRotulo),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
