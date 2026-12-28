import 'package:sim_engine/sim_engine.dart';
import 'package:test/test.dart';

Jugador _jugador(String id, int nivel) => Jugador(
      id: id,
      nombreFicticio: id,
      posicion: 'SF',
      equipo: 'TST',
      edad: 26,
      atrAtaque: nivel,
      atrDefensa: nivel,
      atrTiro3: nivel,
      media: nivel,
      potencial: nivel,
      ptsPg: 12,
      astPg: 3,
      trbPg: 5,
      factorLongevidad: 1,
    );

EquipoPartido _equipo(
  String nombre, {
  int nivel = 79,
  List<int> minutos = const [24, 24, 24, 24, 24, 24, 24, 24, 24, 24],
  double puesto = 1,
  EntrenadorEnPartido? entrenador,
  EstiloDeJuego estilo = const EstiloDeJuego(),
  List<Jugador> bajas = const [],
}) =>
    EquipoPartido(
      nombre: nombre,
      jugadores: [
        for (final (i, m) in minutos.indexed)
          JugadorEnPartido(
            jugador: _jugador('$nombre$i', nivel),
            minutos: m,
            penalizacionFueraDePosicion: puesto,
          ),
      ],
      entrenador: entrenador,
      estilo: estilo,
      bajas: bajas,
    );

PorQue _porQue(EquipoPartido a, EquipoPartido b, {int seed = 1}) =>
    simularPartido(local: a, visitante: b, seed: seed).porQue!;

void main() {
  test('suma la diferencia exacta del marcador, con prórroga y sin ella', () {
    var prorrogas = 0;
    for (var seed = 0; seed < 300; seed++) {
      final b = simularPartido(
        local: _equipo('A',
            nivel: 84,
            minutos: const [48, 48, 48, 48, 48],
            puesto: 0.9,
            bajas: [_jugador('baja', 95)]),
        visitante: _equipo('B',
            entrenador: const EntrenadorEnPartido(ataque: 95, defensa: 90),
            estilo: const EstiloDeJuego(ritmo: Ritmo.rapido)),
        seed: seed,
      );
      if (b.parcialesLocal.length > 4) prorrogas++;
      double suma(PorQue p) => p.puntos.values.reduce((a, b) => a + b);
      final diferencia = b.marcadorLocal - b.marcadorVisitante;
      expect(suma(b.porQuePara('A')!), closeTo(diferencia, 1e-6));
      expect(suma(b.porQuePara('B')!), closeTo(-diferencia, 1e-6));
      expect(b.porQuePara('C'), isNull);
    }
    expect(prorrogas, greaterThan(0));
  });

  test('dos equipos iguales: solo cuentan la pista y el acierto', () {
    final p = _porQue(_equipo('A'), _equipo('B'));
    for (final f in FactorDePartido.values.where((f) => f.seTrabaja)) {
      expect(p[f], closeTo(0, 1e-9), reason: f.name);
    }
    expect(p[FactorDePartido.campo], PesosAtributos.ventajaDeCampo);
  });

  test('cada cosa cae en su factor y no en otro', () {
    void soloCambia(EquipoPartido equipo, FactorDePartido factor, Matcher m) {
      final p = _porQue(equipo, _equipo('B'));
      expect(p[factor], m, reason: factor.name);
      for (final f in FactorDePartido.values) {
        if (f.seTrabaja && f != factor) {
          expect(p[f], closeTo(0, 1e-9), reason: '${factor.name}: ${f.name}');
        }
      }
    }

    final gana = greaterThan(0.5), pierde = lessThan(-0.5);
    soloCambia(_equipo('A', nivel: 86), FactorDePartido.plantilla, gana);
    soloCambia(_equipo('A', puesto: 0.9), FactorDePartido.puestos, pierde);
    soloCambia(_equipo('A', minutos: const [48, 48, 48, 48, 48]),
        FactorDePartido.cansancio, pierde);
    soloCambia(
        _equipo('A',
            entrenador: const EntrenadorEnPartido(ataque: 95, defensa: 95)),
        FactorDePartido.entrenador,
        gana);
  });

  test('una baja importa solo si era mejor que los que juegan', () {
    double bajas(int nivel) => _porQue(
        _equipo('A', bajas: [_jugador('x', nivel)]),
        _equipo('B'))[FactorDePartido.bajas];
    expect(bajas(60), closeTo(0, 1e-9));
    expect(bajas(95), lessThan(-0.5));
    expect(bajas(98), lessThan(bajas(90)));
  });

  test('las bajas explican el partido pero no lo cambian', () {
    Boxscore jugar(List<Jugador> bajas) => simularPartido(
        local: _equipo('A', bajas: bajas), visitante: _equipo('B'), seed: 9);
    final sin = jugar([]), con = jugar([_jugador('x', 95)]);
    expect(con.marcadorLocal, sin.marcadorLocal);
    expect(con.marcadorVisitante, sin.marcadorVisitante);
  });

  test('se guarda y se recupera; lo de antes de existir es nulo', () {
    final p = _porQue(_equipo('A', nivel: 85), _equipo('B'));
    expect(PorQue.desdeJson(p.aJson())!.puntos, p.puntos);
    expect(PorQue.desdeJson(null), isNull);
    expect(PorQue.media([p, p.delOtroLado.delOtroLado]).puntos, p.puntos);
  });
}
