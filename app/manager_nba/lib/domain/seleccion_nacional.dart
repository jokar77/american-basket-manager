/// Los veranos con la selección en el Modo Carrera: Mundial, Juegos y el
/// campeonato continental que le toque a tu país, con el calendario real
/// (cada uno cada cuatro años, así que de cada cuatro veranos solo uno
/// queda libre).
///
/// No se simulan las otras selecciones partido a partido: cada ronda es un
/// cruce contra un rival de nivel creciente, y lo que pesa es la fuerza de
/// tu país más lo bueno que seas tú.
library;

import 'dart:math';

enum TorneoSeleccion { mundial, juegos, eurobasket, americup, asiaCup }

/// Cómo quedaste. El `name` se guarda en la base.
enum PuestoSeleccion { oro, plata, bronce, cuarto, cuartos, grupos }

/// Prima total de un torneo: incluye la participación y aumenta al pasar
/// de ronda. Las competiciones continentales pagan la mitad. Se calcula
/// a partir del resultado histórico, sin depender de un cobro repetible.
int primaSeleccionJugador(TorneoSeleccion torneo, PuestoSeleccion puesto) {
  final mundial = switch (puesto) {
    PuestoSeleccion.grupos => 2000000,
    PuestoSeleccion.cuartos => 4000000,
    PuestoSeleccion.cuarto => 6000000,
    PuestoSeleccion.bronce => 9000000,
    PuestoSeleccion.plata => 12000000,
    PuestoSeleccion.oro => 16000000,
  };
  return torneo == TorneoSeleccion.mundial || torneo == TorneoSeleccion.juegos
      ? mundial : mundial ~/ 2;
}

const medallas = [
  PuestoSeleccion.oro,
  PuestoSeleccion.plata,
  PuestoSeleccion.bronce,
];

/// Fuerza de cada selección sin contarte a ti.
const _nivelDeSeleccion = <String, int>{
  'USA': 96, 'FRA': 90, 'SRB': 90, 'DEU': 90, 'CAN': 90, 'ESP': 88,
  'AUS': 87, 'GRC': 85, 'LTU': 85, 'TUR': 85, 'SVN': 84, 'ITA': 84,
  'BRA': 83, 'ARG': 82, 'HRV': 81, 'PRI': 79, 'DOM': 78, 'ISR': 78,
  'CHN': 75, 'MEX': 74, //
};

const _america = {'USA', 'CAN', 'ARG', 'BRA', 'DOM', 'PRI', 'MEX'};
const _asia = {'CHN', 'AUS'};

int _nivel(String pais) => _nivelDeSeleccion[pais] ?? 80;

/// El verano en el que se cumple [edad]. Toda carrera empieza con 16 años
/// en la temporada 2026-27, que termina en el verano de 2027.
int anioDeVerano(int edad) => 2027 + edad - 17;

/// El torneo que se juega en [anio] para [pais], o null si toca descansar.
TorneoSeleccion? torneoDelVerano(int anio, String pais) => switch (anio % 4) {
      3 => TorneoSeleccion.mundial,
      0 => TorneoSeleccion.juegos,
      1 => _america.contains(pais)
          ? TorneoSeleccion.americup
          : _asia.contains(pais)
              ? TorneoSeleccion.asiaCup
              : TorneoSeleccion.eurobasket,
      _ => null,
    };

/// La media con la que te empiezan a llamar: en Estados Unidos hay que ser
/// una estrella, en México basta con ser jugador NBA.
int mediaParaSerConvocado(String pais) =>
    (70 + (_nivel(pais) - 74) * 0.8).round();

bool teConvocan({
  required String pais,
  required int media,
  required TorneoSeleccion torneo,
  required Random rng,
}) {
  if (media + rng.nextInt(3) - 1 < mediaParaSerConvocado(pais)) return false;
  // A los Juegos van doce selecciones: las flojas se quedan fuera a menudo.
  if (torneo == TorneoSeleccion.juegos) {
    final fuerza = _nivel(pais) + (media - 80) * 0.35;
    return rng.nextDouble() < ((fuerza - 70) / 16).clamp(0.1, 1.0);
  }
  return true;
}

PuestoSeleccion jugarTorneoDeSeleccion({
  required String pais,
  required int media,
  required TorneoSeleccion torneo,
  required Random rng,
}) {
  // A la AmeriCup Estados Unidos no manda a sus estrellas.
  final base = torneo == TorneoSeleccion.americup && pais == 'USA'
      ? 84
      : _nivel(pais);
  final fuerza = base + (media - 80) * 0.4;
  // El rival típico de grupos, cuartos, semifinal y final.
  final rivales = switch (torneo) {
    TorneoSeleccion.mundial || TorneoSeleccion.juegos => [80, 87, 92, 95],
    TorneoSeleccion.eurobasket => [79, 86, 90, 93],
    TorneoSeleccion.americup => [76, 82, 86, 89],
    TorneoSeleccion.asiaCup => [71, 78, 83, 88],
  };
  bool gana(int ronda) =>
      rng.nextDouble() < 1 / (1 + exp((rivales[ronda] - fuerza) / 4.5));

  if (!gana(0)) return PuestoSeleccion.grupos;
  if (!gana(1)) return PuestoSeleccion.cuartos;
  if (!gana(2)) {
    return gana(2) ? PuestoSeleccion.bronce : PuestoSeleccion.cuarto;
  }
  return gana(3) ? PuestoSeleccion.oro : PuestoSeleccion.plata;
}
