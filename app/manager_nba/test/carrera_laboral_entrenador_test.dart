import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/domain/carrera_laboral_entrenador.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:manager_nba/domain/partida_entrenador.dart';

void main() {
  test('ofertas reales: no hay propuesta del campeon ni plazas inventadas', () {
    final ofertas = seleccionarOfertasLaborales(
      vacantes: const [
        VacanteLaboral(equipo: 'BOS', objetivo: 30, victorias: 20,
          sueldoMaximo: 3000000, afinidad: 95),
        VacanteLaboral(equipo: 'DET', objetivo: 30, victorias: 20,
          sueldoMaximo: 2000000, afinidad: 90),
      ],
      prestigio: 30,
      victoriasUsuario: 42,
      habilidades: HabilidadesEntrenador(),
      salarioPretendido: 3000000,
      campeon: 'BOS',
    );
    expect(ofertas.map((o) => o.equipo), ['DET']);
    expect(ofertas.single.salario, 2000000);
    final estado = EstadoEntrenadorUsuario(
      entrenadorId: 1, nombre: 'Prueba', inicio: InicioEntrenador.libre,
      equipo: 'BOS', habilidades: HabilidadesEntrenador(),
      ofertasLaborales: ofertas, temporadaOfertas: 2,
      partidoAvisoDirectiva: 30,
    );
    expect(EstadoEntrenadorUsuario.desdeJson(estado.aJson()).aJson(), estado.aJson());
  });

  test('los retos plurianuales toleran el primer ano y premian un titulo', () {
    final temprano = evaluarTemporadaTecnico(prestigio: 20, confianza: 60,
      objetivo: 40, victorias: 30, plazoCumplido: false, titulo: false);
    final tarde = evaluarTemporadaTecnico(prestigio: 20, confianza: 60,
      objetivo: 40, victorias: 30, plazoCumplido: true, titulo: false);
    expect(temprano.confianza, greaterThan(tarde.confianza));
    final campeon = evaluarTemporadaTecnico(prestigio: 20, confianza: 60,
      objetivo: 40, victorias: 40, plazoCumplido: true, titulo: true);
    expect(campeon.prestigio, greaterThan(20));
    expect(margenPorObjetivo(-3), 0);
    expect(margenPorObjetivo(3), 3000000);
  });

  test('una destitucion exige advertencia, tiempo, crisis grave y azar', () {
    final aviso = revisarRendimientoTecnico(confianza: 42, jugados: 32,
      victorias: 7, objetivo: 50, avisoEn: 0, azar: 0);
    expect(aviso.aviso, AvisoLaboral.advertencia);
    expect(aviso.avisoEn, 32);
    expect(revisarRendimientoTecnico(confianza: 15, jugados: 40,
      victorias: 8, objetivo: 50, avisoEn: 32, azar: 0).aviso,
      AvisoLaboral.ninguno);
    expect(revisarRendimientoTecnico(confianza: 15, jugados: 48,
      victorias: 9, objetivo: 50, avisoEn: 32, azar: 0.9).aviso,
      AvisoLaboral.ninguno);
    expect(revisarRendimientoTecnico(confianza: 15, jugados: 48,
      victorias: 9, objetivo: 50, avisoEn: 32, azar: 0).aviso,
      AvisoLaboral.despedido);
    expect(revisarRendimientoTecnico(confianza: 30, jugados: 48,
      victorias: 30, objetivo: 50, avisoEn: 32, azar: 0).avisoEn, 0);
  });
}
