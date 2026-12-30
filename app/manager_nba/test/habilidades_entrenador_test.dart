import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/domain/equipos_info.dart';
import 'package:manager_nba/domain/equipos_especiales.dart';
import 'package:manager_nba/domain/filosofia_franquicia.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:sim_engine/sim_engine.dart' as sim;

void main() {
  test('el presupuesto inicial reserva tres puntos por grupo y dos libres', () {
    final reparto = HabilidadesEntrenador({
      for (final grupo in GrupoHabilidad.values)
        HabilidadEntrenador.values.firstWhere((h) => h.grupo == grupo): 3,
    });
    expect(reparto.puntosInvertidos, 12);
    expect(reparto.repartoInicialValido, isTrue);
    expect(reparto.creacionCompleta, isFalse);
    final terminado = reparto.mejorar(HabilidadEntrenador.labia);
    expect(terminado.puntosLibresUtilizados, 2);
    expect(terminado.puntosInvertidos, 14);
    expect(terminado.creacionCompleta, isTrue);
    expect(reparto.nivel(HabilidadEntrenador.labia), 3);
    expect(terminado.mejorar(HabilidadEntrenador.liderazgo).repartoInicialValido,
        isFalse);
  });

  test('no puedes gastar los puntos reservados ni superar cinco niveles', () {
    final perfil = HabilidadesEntrenador({HabilidadEntrenador.labia: 5});
    expect(perfil.puntosInvertidos, 7);
    expect(perfil.repartoInicialValido, isFalse);
    expect(() => perfil.mejorar(HabilidadEntrenador.labia), throwsRangeError);
    expect(() => HabilidadesEntrenador({HabilidadEntrenador.labia: -1}),
        throwsRangeError);
    expect([for (var i = 0; i < 5; i++) costeDeMejorar(i)], [1, 1, 1, 2, 2]);
  });

  test('la progresion anual permite completar todo en 14 temporadas excelentes',
      () {
    final completo = HabilidadesEntrenador({
      for (final habilidad in HabilidadEntrenador.values) habilidad: 5,
    });
    expect(completo.puntosInvertidos, 84);
    expect(puntosPorTemporada(objetivoCumplido: false, objetivoSuperado: false), 3);
    expect(puntosPorTemporada(objetivoCumplido: true, objetivoSuperado: false), 4);
    final premio = puntosPorTemporada(
        objetivoCumplido: true, objetivoSuperado: true);
    expect(puntosIniciales + 14 * premio, completo.puntosInvertidos);
    expect(HabilidadesEntrenador.desdeJson(completo.aJson()).aJson(),
        completo.aJson());
    expect(HabilidadesEntrenador.desdeJson({'labia': 2})
        .nivel(HabilidadEntrenador.liderazgo), 0);
  });

  test('las treinta franquicias tienen filosofia y los perfiles son estables',
      () {
    expect(filosofiasHistoricas.keys.toSet(), equiposInfo.keys.where(esFranquicia).toSet());
    expect(filosofiasHistoricas.length, 30);
    HabilidadesEntrenador perfil() =>
        perfilInicialDeEntrenador(id: 42, ataque: 84, defensa: 72, desarrollo: 65);
    expect(perfil().aJson(), perfil().aJson());
    expect(perfil().aJson().values, everyElement(inInclusiveRange(0, 5)));
    expect(afinidadConFilosofia('CHO', perfil()), isNull);
    expect(afinidadConFilosofia('GSW', HabilidadesEntrenador({
      HabilidadEntrenador.tiroExterior: 5,
      HabilidadEntrenador.juegoColectivo: 5,
    })), 100);
    expect(afinidadConFilosofia('GSW', HabilidadesEntrenador()), 0);
  });

  List<sim.JugadorEnPartido> plantilla(int tiro) => [
    for (final posicion in ['PG', 'SG', 'SF', 'PF', 'C'])
      sim.JugadorEnPartido(
        jugador: sim.Jugador(
          id: posicion, nombreFicticio: posicion, posicion: posicion,
          equipo: 'GSW', edad: 27, atrAtaque: 75, atrDefensa: 75,
          atrTiro3: tiro, media: 75, potencial: 80, ptsPg: 10,
          astPg: 3, trbPg: 4, factorLongevidad: 1,
        ),
        minutos: 48,
      ),
  ];

  test('el banquillo respeta las plantillas y mantiene el fallback anterior', () {
    const tecnico = sim.EntrenadorEnPartido(
      ataque: 80, defensa: 80,
      preferencia: sim.EstiloDeJuego(ataque: sim.EstiloDeAtaque.triples),
    );
    final tiradores = plantilla(90);
    final noTiradores = plantilla(30);
    expect(estiloDelBanquillo('GSW', tiradores, tecnico).ataque,
        sim.EstiloDeAtaque.triples);
    expect(estiloDelBanquillo('GSW', noTiradores, tecnico).ataque,
        isNot(sim.EstiloDeAtaque.triples));
    expect(estiloDelBanquillo('GSW', tiradores, null),
        sim.EstiloDeJuego.recomendadoPara(tiradores));
    expect(estiloDelBanquillo('GSW', [], tecnico),
        sim.EstiloDeJuego.recomendadoPara([]));
  });
}
