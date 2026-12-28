import 'package:material_ui/material_ui.dart';

import '../i18n/textos.dart';
import '../data/database/app_database.dart';
import '../domain/entrenadores_repository.dart' show formatearMillones;
import '../domain/equipos_info.dart';
import '../domain/traspasos_repository.dart';
import 'confirmar_traspaso.dart';
import 'equipo_logo.dart';
import 'estilo.dart';

/// El contrato de un jugador en una línea: "3 años · 40,0M al año". La usan
/// tanto las ofertas entrantes de la CPU como el buscador automático de la
/// mesa de traspasos — antes cada una tenía la suya y no enseñaban lo mismo
/// (una el contrato, la otra la edad), así que juzgabas una propuesta con
/// menos datos que la otra según por dónde hubiera llegado.
String contratoEnUnaLinea(BuildContext context, Jugador j) {
  final anios = t(context).aniosDeContrato(j.aniosContrato);
  return t(context).contratoAnioMillones(anios, formatearMillones(j.salario));
}

/// La lista de traspasos que ha encontrado el buscador automático. Todos
/// están ya aprobados por el otro equipo: si eliges uno, se cierra. La
/// usan tanto la mesa de traspasos (lupa sobre un jugador) como cualquier
/// otro sitio desde el que quieras "intentar traspasar" a alguien, p. ej.
/// la ficha de un jugador rival desde Clasificación.
class HojaDePropuestas extends StatelessWidget {
  final String titulo;
  final String vacio;
  final List<PropuestaTraspaso> propuestas;

  const HojaDePropuestas({
    super.key,
    required this.titulo,
    required this.vacio,
    required this.propuestas,
  });

  Future<void> _cerrar(BuildContext context, PropuestaTraspaso p) async {
    final si = await confirmarTraspaso(
      context,
      recibes: p.jugadoresQueLlegan,
      recibesPicks: p.picksQueLlegan,
      entregas: p.jugadoresQueSalen,
      entregasPicks: p.picksQueSalen,
    );
    if (si && context.mounted) Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            if (propuestas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(vacio),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: propuestas.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = propuestas[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              EquipoLogo(
                                  codigoEquipo: p.equipoRival, tamano: 26),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                    infoDe(p.equipoRival).nombreCompleto,
                                    style: titular(Estilo.de(context))),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PiezasDeTraspaso(
                              titulo: t(context).recibesLabel,
                              jugadores: p.jugadoresQueLlegan,
                              picks: p.picksQueLlegan),
                          const SizedBox(height: 12),
                          PiezasDeTraspaso(
                              titulo: t(context).entregasLabel,
                              jugadores: p.jugadoresQueSalen,
                              picks: p.picksQueSalen),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => _cerrar(context, p),
                              child: Text(t(context).traspasarBtn),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
