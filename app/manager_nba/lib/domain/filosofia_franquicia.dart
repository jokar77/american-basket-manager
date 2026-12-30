import 'package:sim_engine/sim_engine.dart' as sim;

import 'habilidades_entrenador.dart';

/// Las preferencias de una franquicia recuerdan sus etapas históricas,
/// pero no obligan a entrenar siempre de la misma manera.
class FilosofiaFranquicia {
  final List<HabilidadEntrenador> prioridades;
  final sim.EstiloDeJuego estilo;

  const FilosofiaFranquicia(
    this.prioridades, [
    this.estilo = const sim.EstiloDeJuego(),
  ]);
}

const _colectivo = HabilidadEntrenador.juegoColectivo;
const _tiro = HabilidadEntrenador.tiroExterior;
const _interior = HabilidadEntrenador.juegoInterior;
const _defensaExt = HabilidadEntrenador.defensaExterior;
const _defensaInt = HabilidadEntrenador.defensaInterior;
const _ritmo = HabilidadEntrenador.controlDelRitmo;
const _jovenes = HabilidadEntrenador.desarrolloJuvenil;
const _fisico = HabilidadEntrenador.preparacionFisica;
const _liderazgo = HabilidadEntrenador.liderazgo;

/// El club con identidad menos definida mantiene una preferencia flexible.
const filosofiasHistoricas = <String, FilosofiaFranquicia>{
  'ATL': FilosofiaFranquicia([_colectivo, _ritmo],
      sim.EstiloDeJuego(ritmo: sim.Ritmo.rapido)),
  'BOS': FilosofiaFranquicia([_colectivo, _defensaExt],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.defensiva)),
  'BRK': FilosofiaFranquicia([_defensaExt, _ritmo],
      sim.EstiloDeJuego(ritmo: sim.Ritmo.rapido)),
  'CHI': FilosofiaFranquicia([_defensaExt, _colectivo],
      sim.EstiloDeJuego(defensa: sim.EstiloDeDefensa.perimetro)),
  'CHO': FilosofiaFranquicia([]),
  'CLE': FilosofiaFranquicia([_liderazgo]),
  'DAL': FilosofiaFranquicia([_tiro, _colectivo],
      sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.triples)),
  'DEN': FilosofiaFranquicia([_colectivo, _ritmo],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.ofensiva)),
  'DET': FilosofiaFranquicia([_defensaInt, _defensaExt],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.defensiva,
          defensa: sim.EstiloDeDefensa.interior)),
  'GSW': FilosofiaFranquicia([_tiro, _colectivo],
      sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.triples)),
  'HOU': FilosofiaFranquicia([_tiro, _ritmo],
      sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.triples)),
  'IND': FilosofiaFranquicia([_tiro, _colectivo],
      sim.EstiloDeJuego(ritmo: sim.Ritmo.rapido)),
  'LAC': FilosofiaFranquicia([]),
  'LAL': FilosofiaFranquicia([_ritmo, _liderazgo],
      sim.EstiloDeJuego(ritmo: sim.Ritmo.rapido)),
  'MEM': FilosofiaFranquicia([_defensaInt, _interior],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.defensiva,
          ritmo: sim.Ritmo.lento)),
  'MIA': FilosofiaFranquicia([_fisico, _defensaExt, _liderazgo],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.defensiva)),
  'MIL': FilosofiaFranquicia([_interior, _defensaInt],
      sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.interior)),
  'MIN': FilosofiaFranquicia([_defensaInt, _interior],
      sim.EstiloDeJuego(defensa: sim.EstiloDeDefensa.interior)),
  'NOP': FilosofiaFranquicia([]),
  'NYK': FilosofiaFranquicia([_defensaInt, _ritmo],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.defensiva,
          ritmo: sim.Ritmo.lento)),
  'OKC': FilosofiaFranquicia([_jovenes, _defensaExt]),
  'ORL': FilosofiaFranquicia([_interior, _tiro],
      sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.interior)),
  'PHI': FilosofiaFranquicia([_interior, _defensaInt],
      sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.interior)),
  'PHO': FilosofiaFranquicia([_ritmo, _colectivo],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.ofensiva,
          ritmo: sim.Ritmo.rapido)),
  'POR': FilosofiaFranquicia([_colectivo]),
  'SAC': FilosofiaFranquicia([_colectivo, _interior],
      sim.EstiloDeJuego(mentalidad: sim.Mentalidad.ofensiva)),
  'SAS': FilosofiaFranquicia([_colectivo, _jovenes]),
  'TOR': FilosofiaFranquicia([_defensaExt, _jovenes]),
  'UTA': FilosofiaFranquicia([_colectivo, _interior],
      sim.EstiloDeJuego(ritmo: sim.Ritmo.lento)),
  'WAS': FilosofiaFranquicia([]),
};

FilosofiaFranquicia filosofiaDe(String equipo) =>
    filosofiasHistoricas[equipo] ?? const FilosofiaFranquicia([]);

/// Afinidad con las prioridades históricas, independiente de la media general.
/// Un club flexible no recibe un bonus ni un castigo por sus preferencias.
int? afinidadConFilosofia(String equipo, HabilidadesEntrenador habilidades) {
  final prioridades = filosofiaDe(equipo).prioridades;
  if (prioridades.isEmpty) return null;
  final suma = prioridades.fold(0, (suma, h) => suma + habilidades.nivel(h));
  return (100 * suma / (prioridades.length * nivelMaximoHabilidad)).round();
}

/// La especialidad viaja con el entrenador cuando cambia de equipo.
sim.EstiloDeJuego preferenciaTacticaDe({
  required HabilidadesEntrenador habilidades,
  required int id,
  required int ataque,
  required int defensa,
}) {
  final tiro = habilidades.nivel(_tiro);
  final interior = habilidades.nivel(_interior);
  final colectivo = habilidades.nivel(_colectivo);
  final exteriorDef = habilidades.nivel(_defensaExt);
  final interiorDef = habilidades.nivel(_defensaInt);
  return sim.EstiloDeJuego(
    mentalidad: ataque - defensa >= 6
        ? sim.Mentalidad.ofensiva
        : defensa - ataque >= 6
            ? sim.Mentalidad.defensiva
            : sim.Mentalidad.equilibrada,
    ataque: tiro > interior && tiro > colectivo
        ? sim.EstiloDeAtaque.triples
        : interior > tiro && interior > colectivo
            ? sim.EstiloDeAtaque.interior
            : sim.EstiloDeAtaque.equilibrado,
    defensa: exteriorDef > interiorDef
        ? sim.EstiloDeDefensa.perimetro
        : interiorDef > exteriorDef
            ? sim.EstiloDeDefensa.interior
            : sim.EstiloDeDefensa.equilibrada,
    ritmo: habilidades.nivel(_ritmo) < 3
        ? sim.Ritmo.normal
        : id.isEven
            ? sim.Ritmo.rapido
            : sim.Ritmo.lento,
  );
}

/// La rotación sigue siendo la parte decisiva. Los pequeños desempates
/// favorecen al entrenador y al club, pero no fuerzan una táctica que haga
/// rendir mal al equipo. No se toca la aportación numérica del motor.
sim.EstiloDeJuego estiloDelBanquillo(
  String equipo,
  List<sim.JugadorEnPartido> jugadores,
  sim.EntrenadorEnPartido? entrenador,
) {
  final preferencia = entrenador?.preferencia;
  final recomendado = sim.EstiloDeJuego.recomendadoPara(jugadores);
  if (preferencia == null || jugadores.isEmpty) return recomendado;
  final historico = filosofiaDe(equipo).estilo;

  T elegir<T extends Enum>(
    List<T> opciones,
    T preferido,
    T historia,
    T neutro,
    double Function(T, List<sim.JugadorEnPartido>) encaje,
  ) {
    double valor(T opcion) {
      final base = encaje(opcion, jugadores);
      if (base < -0.3) return base;
      return base +
          (opcion == preferido && preferido != neutro ? 0.18 : 0) +
          (opcion == historia && historia != neutro ? 0.08 : 0);
    }

    return opciones.reduce((a, b) => valor(b) > valor(a) ? b : a);
  }

  return sim.EstiloDeJuego(
    mentalidad: elegir(sim.Mentalidad.values, preferencia.mentalidad,
        historico.mentalidad, sim.Mentalidad.equilibrada, sim.encajeDeMentalidad),
    ataque: elegir(sim.EstiloDeAtaque.values, preferencia.ataque,
        historico.ataque, sim.EstiloDeAtaque.equilibrado, sim.encajeDeAtaque),
    defensa: elegir(sim.EstiloDeDefensa.values, preferencia.defensa,
        historico.defensa, sim.EstiloDeDefensa.equilibrada, sim.encajeDeDefensa),
    ritmo: elegir(sim.Ritmo.values, preferencia.ritmo,
        historico.ritmo, sim.Ritmo.normal, sim.encajeDeRitmo),
  );
}
