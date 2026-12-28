import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/logros_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/equipo_logo.dart';
import '../../shared/estilo.dart';
import 'medalla_de_logro.dart';

typedef _Datos = ({
  Map<Logro, LogrosConseguido> conseguidos,
  Map<Logro, ({int llevas, int total})> progreso,
});

/// Todos los logros del juego, por metales: los que tienes, con el equipo
/// con el que cayeron, y los que faltan, en gris.
class LogrosScreen extends StatefulWidget {
  const LogrosScreen({super.key});

  @override
  State<LogrosScreen> createState() => _LogrosScreenState();
}

class _LogrosScreenState extends State<LogrosScreen> {
  late final Future<_Datos> _datos = _cargar();

  Future<_Datos> _cargar() async => (
        conseguidos: await leerLogros(),
        progreso: await progresoDeLogros(),
      );

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final textos = t(context);
    return Scaffold(
      backgroundColor: e.fondo,
      appBar: BarraNeutraAppBar(titulo: textos.logros),
      body: FutureBuilder<_Datos>(
        future: _datos,
        builder: (context, snapshot) {
          final datos = snapshot.data;
          if (datos == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                children: [
                  _Recuento(conseguidos: datos.conseguidos.keys.toSet()),
                  for (final medalla in Medalla.values) ...[
                    const SizedBox(height: 24),
                    SeparadorSeccion(
                        titulo: textos.medalla(medalla), acento: e.marca),
                    for (final logro in Logro.values)
                      if (logro.medalla == medalla)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: _FilaDeLogro(
                            logro: logro,
                            conseguido: datos.conseguidos[logro],
                            progreso: datos.progreso[logro],
                          ),
                        ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Cuántos llevas de cada metal.
class _Recuento extends StatelessWidget {
  final Set<Logro> conseguidos;

  const _Recuento({required this.conseguidos});

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    return Row(
      children: [
        for (final medalla in Medalla.values)
          Expanded(
            child: Column(
              children: [
                MedallaDeLogro(medalla: medalla, tamano: 48),
                const SizedBox(height: 8),
                Text(
                  t(context).nDeTotal(
                    conseguidos.where((l) => l.medalla == medalla).length,
                    Logro.values.where((l) => l.medalla == medalla).length,
                  ),
                  style: cifra(e, tamano: 18),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FilaDeLogro extends StatelessWidget {
  final Logro logro;
  final LogrosConseguido? conseguido;
  final ({int llevas, int total})? progreso;

  const _FilaDeLogro({
    required this.logro,
    required this.conseguido,
    required this.progreso,
  });

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final textos = t(context);
    final conseguido = this.conseguido;
    final progreso = this.progreso;
    return PanelCortado(
      fondo: conseguido == null ? e.panelSuave : e.panel,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            MedallaDeLogro(
                medalla: logro.medalla, conseguido: conseguido != null),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    textos.logro(logro).titulo,
                    style: titular(e,
                        color: conseguido == null ? e.textoTenue : e.texto,
                        tamano: 19),
                  ),
                  const SizedBox(height: 3),
                  Text(textos.logro(logro).texto,
                      style: TextStyle(fontSize: 13, color: e.textoTenue)),
                  if (conseguido == null && progreso != null) ...[
                    const SizedBox(height: 6),
                    Text(textos.nDeTotal(progreso.llevas, progreso.total),
                        style: rotulo(e, color: e.texto, tamano: 11)),
                  ],
                ],
              ),
            ),
            if (conseguido != null) ...[
              const SizedBox(width: 12),
              EquipoLogo(codigoEquipo: conseguido.equipo, tamano: 34),
            ],
          ],
        ),
      ),
    );
  }
}
