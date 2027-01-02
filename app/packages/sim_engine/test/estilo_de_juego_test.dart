import 'package:sim_engine/sim_engine.dart';
import 'package:test/test.dart';

void main() {
  /// Diez jugadores, dos por puesto, con los atributos que se pidan.
  List<JugadorEnPartido> plantilla({
    int ataque = 78,
    int defensa = 77,
    int tiro3 = 74,
    int? ataqueDentro,
    int? ataqueEstrella,
    int edad = 26,
  }) =>
      [
        for (final (i, p) in ['PG', 'SG', 'SF', 'PF', 'C'].indexed)
          for (final titular in [true, false])
            JugadorEnPartido(
              jugador: Jugador(
                id: '$p$titular',
                nombreFicticio: '$p$titular',
                posicion: p,
                equipo: 'X',
                edad: edad,
                atrAtaque: i == 0 && titular && ataqueEstrella != null
                    ? ataqueEstrella
                    : i >= 3
                        ? ataqueDentro ?? ataque
                        : ataque,
                atrDefensa: defensa,
                atrTiro3: tiro3,
                media: 78,
                potencial: 80,
                ptsPg: 12,
                astPg: 3,
                trbPg: 5,
                factorLongevidad: 1,
              ),
              minutos: titular ? 32 : 16,
              esEstrellaAtaque: i == 0 && titular,
            ),
      ];

  test('cada plantilla recibe el estilo que le pega', () {
    EstiloDeJuego de(List<JugadorEnPartido> j) =>
        EstiloDeJuego.recomendadoPara(j);

    expect(de(plantilla(tiro3: 88)).ataque, EstiloDeAtaque.triples);
    expect(de(plantilla(tiro3: 60, ataqueDentro: 90)).ataque,
        EstiloDeAtaque.interior);
    expect(de(plantilla(tiro3: 60, ataqueEstrella: 99)).ataque,
        EstiloDeAtaque.estrella);
    expect(de(plantilla(defensa: 88)).mentalidad, Mentalidad.defensiva);
    expect(de(plantilla(defensa: 66)).mentalidad, Mentalidad.ofensiva);
    expect(de(plantilla(edad: 22)).ritmo, Ritmo.rapido);
    expect(de(plantilla(edad: 32)).ritmo, Ritmo.lento);
    expect(de(plantilla()).mentalidad, Mentalidad.equilibrada);
    expect(de(plantilla()).ritmo, Ritmo.normal);
  });

  int victorias(List<JugadorEnPartido> jugadores, EstiloDeJuego estilo,
      {void Function(Boxscore)? ver}) {
    var ganados = 0;
    for (var i = 0; i < 4000; i++) {
      final r = simularPartido(
        local:
            EquipoPartido(nombre: 'A', jugadores: jugadores, estilo: estilo),
        visitante: EquipoPartido(nombre: 'B', jugadores: plantilla()),
        seed: i,
      );
      if (r.marcadorLocal > r.marcadorVisitante) ganados++;
      ver?.call(r);
    }
    return ganados;
  }

  test('acertar con el estilo suma y equivocarse resta, sin ser decisivo', () {
    const triples = EstiloDeJuego(ataque: EstiloDeAtaque.triples);
    for (final (jugadores, signo) in [
      (plantilla(tiro3: 90), 1),
      (plantilla(tiro3: 60), -1),
    ]) {
      final cambio = signo *
          (victorias(jugadores, triples) -
              victorias(jugadores, const EstiloDeJuego()));
      expect(cambio / 4000, inInclusiveRange(0.002, 0.08));
    }
  });

  test('cerrar una zona dificulta su ataque y deja espacio en la otra', () {
    const triples = EstiloDeJuego(ataque: EstiloDeAtaque.triples);
    const interior = EstiloDeJuego(ataque: EstiloDeAtaque.interior);
    const perimetro = EstiloDeJuego(defensa: EstiloDeDefensa.perimetro);
    const dentro = EstiloDeJuego(defensa: EstiloDeDefensa.interior);
    final buenos = plantilla(defensa: 90);
    final flojos = plantilla(defensa: 70);

    expect(triples.aporteContra(perimetro, buenos), lessThan(0));
    expect(interior.aporteContra(dentro, buenos), lessThan(0));
    expect(triples.aporteContra(dentro, buenos), greaterThan(0));
    expect(interior.aporteContra(perimetro, buenos), greaterThan(0));
    expect(triples.aporteContra(perimetro, buenos),
        lessThan(triples.aporteContra(perimetro, flojos)));
    expect(triples.aporteContra(perimetro, buenos),
        closeTo(-PesosAtributos.maxContrapesoTactico, 1e-9));
    expect(triples.aporteContra(const EstiloDeJuego(), buenos), 0);
    expect(const EstiloDeJuego().aporteContra(perimetro, buenos), 0);
    expect(triples.aporteContra(perimetro, []), 0);
  });

  test('el contrapeso afecta al marcador y se explica como estilo', () {
    final jugadores = plantilla(tiro3: 90, defensa: 85);
    var puntosPerimetro = 0;
    var puntosDentro = 0;
    for (var i = 0; i < 400; i++) {
      Boxscore jugar(EstiloDeDefensa defensa) => simularPartido(
          local: EquipoPartido(
              nombre: 'A',
              jugadores: jugadores,
              estilo: const EstiloDeJuego(ataque: EstiloDeAtaque.triples)),
          visitante: EquipoPartido(
              nombre: 'B',
              jugadores: jugadores,
              estilo: EstiloDeJuego(defensa: defensa)),
          campoNeutral: true,
          seed: i);
      final cerrado = jugar(EstiloDeDefensa.perimetro);
      final abierto = jugar(EstiloDeDefensa.interior);
      puntosPerimetro += cerrado.marcadorLocal;
      puntosDentro += abierto.marcadorLocal;
      for (final partido in [cerrado, abierto]) {
        expect(partido.porQue!.puntos.values.reduce((a, b) => a + b),
            closeTo(partido.marcadorLocal - partido.marcadorVisitante, 1e-6));
      }
      expect(abierto.porQue![FactorDePartido.estilo],
          greaterThan(cerrado.porQue![FactorDePartido.estilo]));
    }
    expect(puntosDentro, greaterThan(puntosPerimetro));
  });

  test('el ritmo sube los puntos de los dos y el lento los baja', () {
    int puntos(Ritmo ritmo) {
      var total = 0;
      victorias(plantilla(), EstiloDeJuego(ritmo: ritmo),
          ver: (r) => total += r.marcadorLocal + r.marcadorVisitante);
      return total;
    }

    expect(puntos(Ritmo.rapido), greaterThan(puntos(Ritmo.normal)));
    expect(puntos(Ritmo.lento), lessThan(puntos(Ritmo.normal)));
  });

  test('a ritmo rápido los titulares se cansan antes', () {
    expect(JugadorEnPartido.factorCansancio(34), 1.0);
    expect(
        JugadorEnPartido.factorCansancio(
            34, const EstiloDeJuego(ritmo: Ritmo.rapido).minutosSinCansancio),
        lessThan(1.0));
  });
}
