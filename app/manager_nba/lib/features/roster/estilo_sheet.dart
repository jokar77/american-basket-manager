import 'package:material_ui/material_ui.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

import '../../data/database/app_database.dart';
import '../../domain/estilo_repository.dart';
import '../../domain/entrenadores_repository.dart';
import '../../domain/filosofia_franquicia.dart';
import '../../domain/franquicia_repository.dart';
import '../../domain/tutorial_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/contraste.dart';
import '../../shared/estilo.dart';
import '../tutorial/consejo_tutorial.dart';

/// El estilo en pocas palabras, para el botón de la alineación: solo lo que
/// se sale del término medio.
String resumenDeEstilo(Textos textos, sim.EstiloDeJuego? estilo) {
  if (estilo == null) return textos.estiloAutomatico;
  final partes = [
    if (estilo.mentalidad != sim.Mentalidad.equilibrada)
      textos.nombreMentalidad(estilo.mentalidad),
    if (estilo.ataque != sim.EstiloDeAtaque.equilibrado)
      textos.nombreEstiloAtaque(estilo.ataque),
    if (estilo.defensa != sim.EstiloDeDefensa.equilibrada)
      '${textos.defensa}: ${textos.nombreEstiloDefensa(estilo.defensa)}',
    if (estilo.ritmo != sim.Ritmo.normal)
      '${textos.ritmo}: ${textos.nombreRitmo(estilo.ritmo)}',
  ];
  return partes.isEmpty
      ? textos.nombreEstiloAtaque(sim.EstiloDeAtaque.equilibrado)
      : partes.join(' · ');
}

/// La hoja donde se elige cómo juega tu equipo. [jugadores] es la rotación
/// tal y como está ahora en pantalla: de ella sale lo bien que va cada
/// opción. Cada cambio se guarda en el momento.
Future<void> elegirEstilo(
  BuildContext context, {
  required AppDatabase db,
  required sim.EstiloDeJuego? estilo,
  required List<sim.JugadorEnPartido> jugadores,
  required ValueChanged<sim.EstiloDeJuego?> onCambio,
}) async {
  final equipo = jugadores.isEmpty ? null : await leerEquipoFranquicia(db);
  final entrenador = equipo == null
      ? null
      : await entrenadorEnPartidoDe(db, equipo);
  if (!context.mounted) return;
  final recomendado = jugadores.isEmpty
      ? const sim.EstiloDeJuego()
      : estiloDelBanquillo(equipo ?? '', jugadores, entrenador);
  await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => ConsejoTutorial(
        db: db,
        paso: PasoTutorial.estilo,
        child: _HojaDeEstilo(
          estilo: estilo,
          recomendado: recomendado,
          jugadores: jugadores,
          onCambio: (nuevo) {
            guardarEstilo(db, nuevo);
            onCambio(nuevo);
          },
        ),
      ),
    );
}

class _HojaDeEstilo extends StatefulWidget {
  final sim.EstiloDeJuego? estilo;
  final sim.EstiloDeJuego recomendado;
  final List<sim.JugadorEnPartido> jugadores;
  final ValueChanged<sim.EstiloDeJuego?> onCambio;

  const _HojaDeEstilo({
    required this.estilo,
    required this.recomendado,
    required this.jugadores,
    required this.onCambio,
  });

  @override
  State<_HojaDeEstilo> createState() => _HojaDeEstiloState();
}

class _HojaDeEstiloState extends State<_HojaDeEstilo> {
  late sim.EstiloDeJuego? _estilo = widget.estilo;

  /// Lo que haría el entrenador. Sin nadie alineado no hay nada que mirar.
  sim.EstiloDeJuego get _recomendado => widget.recomendado;

  void _poner(sim.EstiloDeJuego? nuevo) {
    setState(() => _estilo = nuevo);
    widget.onCambio(nuevo);
  }

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final textos = t(context);
    // En automático se ve marcado lo que se jugaría, y tocar cualquier
    // opción parte de ahí.
    final actual = _estilo ?? _recomendado;

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        Text(mayus(textos.estiloDeJuego), style: titular(e, tamano: 22)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _estilo == null,
          onChanged: (auto) => _poner(auto ? null : _recomendado),
          title: Text(textos.estiloAutomatico),
          subtitle: Text(textos.estiloAutomaticoDetalle),
        ),
        _Eje<sim.Mentalidad>(
          titulo: textos.mentalidad,
          opciones: sim.Mentalidad.values,
          elegida: actual.mentalidad,
          nombre: textos.nombreMentalidad,
          detalle: textos.detalleMentalidad,
          encaje: sim.encajeDeMentalidad,
          jugadores: widget.jugadores,
          onElegir: (v) => _poner(actual.copyWith(mentalidad: v)),
        ),
        _Eje<sim.EstiloDeAtaque>(
          titulo: textos.ataque,
          opciones: sim.EstiloDeAtaque.values,
          elegida: actual.ataque,
          nombre: textos.nombreEstiloAtaque,
          detalle: textos.detalleEstiloAtaque,
          encaje: sim.encajeDeAtaque,
          jugadores: widget.jugadores,
          onElegir: (v) => _poner(actual.copyWith(ataque: v)),
        ),
        _Eje<sim.EstiloDeDefensa>(
          titulo: textos.defensa,
          opciones: sim.EstiloDeDefensa.values,
          elegida: actual.defensa,
          nombre: textos.nombreEstiloDefensa,
          detalle: textos.detalleEstiloDefensa,
          encaje: sim.encajeDeDefensa,
          jugadores: widget.jugadores,
          onElegir: (v) => _poner(actual.copyWith(defensa: v)),
        ),
        _Eje<sim.Ritmo>(
          titulo: textos.ritmo,
          opciones: sim.Ritmo.values,
          elegida: actual.ritmo,
          nombre: textos.nombreRitmo,
          detalle: textos.detalleRitmo,
          encaje: sim.encajeDeRitmo,
          jugadores: widget.jugadores,
          onElegir: (v) => _poner(actual.copyWith(ritmo: v)),
        ),
      ],
    );
  }
}

/// Una de las cuatro decisiones: sus opciones, qué hace la elegida y si le
/// va a tu plantilla.
class _Eje<T> extends StatelessWidget {
  final String titulo;
  final List<T> opciones;
  final T elegida;
  final String Function(T) nombre;
  final String Function(T) detalle;
  final double Function(T, List<sim.JugadorEnPartido>) encaje;
  final List<sim.JugadorEnPartido> jugadores;
  final ValueChanged<T> onElegir;

  const _Eje({
    required this.titulo,
    required this.opciones,
    required this.elegida,
    required this.nombre,
    required this.detalle,
    required this.encaje,
    required this.jugadores,
    required this.onElegir,
  });

  @override
  Widget build(BuildContext context) {
    final e = Estilo.de(context);
    final textos = t(context);
    final valor = jugadores.isEmpty ? 0.0 : encaje(elegida, jugadores);
    final (icono, color, texto) = switch (valor) {
      > 0.2 => (Icons.thumb_up_alt_outlined, e.bien, textos.encajaBien),
      < -0.2 => (Icons.thumb_down_alt_outlined, e.mal, textos.encajaMal),
      _ => (Icons.remove, e.textoTenue, textos.encajaNormal),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(mayus(titulo), style: titular(e)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final opcion in opciones)
                ChoiceChip(
                  label: Text(nombre(opcion)),
                  selected: opcion == elegida,
                  showCheckmark: false,
                  selectedColor: e.marca,
                  labelStyle: TextStyle(
                    color: opcion == elegida ? textoSobre(e.marca) : e.texto,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => onElegir(opcion),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(detalle(elegida),
              style: TextStyle(fontSize: 13, color: e.textoTenue)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(icono, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(texto,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
