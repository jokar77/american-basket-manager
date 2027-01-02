import 'package:drift/native.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/data/importer/entrenadores_importer.dart';
import 'package:manager_nba/domain/modo_entrenador_repository.dart';
import 'package:manager_nba/domain/tipo_evento_temporada.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/entrenador_usuario_repository.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:manager_nba/domain/partida_entrenador.dart';
import 'package:manager_nba/domain/peticiones_entrenador.dart';
import 'package:manager_nba/domain/peticiones_entrenador_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('la labia y la confianza aumentan la influencia, no garantizan la operación', () {
    final baja = probabilidadDeEscucharTecnico(labia: 0, confianza: 50,
      prestigio: 20, necesidad: 0.5, coste: 0.5);
    final alta = probabilidadDeEscucharTecnico(labia: 5, confianza: 90,
      prestigio: 80, necesidad: 0.5, coste: 0.5);
    expect(baja, greaterThan(0));
    expect(alta, greaterThan(baja));
    expect(alta, lessThan(1));
    expect(probabilidadDeEscucharTecnico(labia: 5, confianza: 90,
      prestigio: 80, necesidad: 0.5, coste: 1), lessThan(alta));
  });

  test('reconstruir protege el futuro sin impedir todos los fichajes', () {
    double coste(int edad, int objetivo, {int picks = 1, int jovenes = 1}) =>
        costeDeTraspasoTecnico(
          valorEntregado: 100, valorRecibido: 100, edadObjetivo: edad,
          primerasRondas: picks, jovenesConRecorrido: jovenes,
          objetivoVictorias: objetivo,
        );
    expect(coste(34, 25), greaterThan(coste(34, 50)));
    expect(coste(34, 25), greaterThan(coste(23, 25)));
    expect(coste(34, 25), greaterThan(coste(34, 25, picks: 0, jovenes: 0)));
    expect(coste(34, 25, picks: 0, jovenes: 0), coste(23, 50, picks: 0, jovenes: 0));
    expect(coste(34, 25), inInclusiveRange(0, 1));
  });

  test('puede solicitar desde el primer día y las respuestas no se duplican', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.temporada).insert(TemporadaCompanion.insert(anioInicio: 2026));
    final inicial = EstadoEntrenadorUsuario(entrenadorId: 1, nombre: 'Prueba',
      inicio: InicioEntrenador.realista, equipo: 'DET', habilidades: HabilidadesEntrenador());
    await guardarEntrenadorUsuario(db, inicial);
    final p = await solicitarAlDirector(db, TipoPeticionTecnica.draft, puesto: 'PG');
    final repetida = await solicitarAlDirector(db, TipoPeticionTecnica.draft, puesto: 'PG');
    expect(repetida.aJson(), p.aJson());
    expect(p.estado, isNot(EstadoPeticionTecnica.pendiente));
    final guardado = (await leerEntrenadorUsuario(db))!;
    expect(guardado.peticiones.single.aJson(), p.aJson());
    expect(guardado.bandeja.mensajes, hasLength(1));
    expect(EstadoEntrenadorUsuario.desdeJson(guardado.aJson()).aJson(), guardado.aJson());
  });

  test('una petición de un jugador concreto respeta el cierre del mercado', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await importarJugadoresSiHaceFalta(db);
    await importarEntrenadoresSiHaceFalta(db);
    await crearCarreraEntrenador(db, nombre: 'Prueba', inicio: InicioEntrenador.libre,
      habilidades: HabilidadesEntrenador({for (final g in GrupoHabilidad.values)
        HabilidadEntrenador.values.firstWhere((h) => h.grupo == g): 3}).mejorar(HabilidadEntrenador.labia), equipo: 'DET');
    await (db.update(db.eventosTemporada)..where((e) => e.tipo.equals(TipoEventoTemporada.fechaLimiteTraspasos.name)))
        .write(EventosTemporadaCompanion(fecha: Value(DateTime(2000))));
    final jugador = await (db.select(db.jugadores)..where((j) => j.equipo.equals('BOS'))..limit(1)).getSingle();
    final resultado = await solicitarAlDirector(db, TipoPeticionTecnica.fichar, jugadorId: jugador.id);
    expect(resultado.motivo, MotivoPeticionTecnica.mercadoCerrado);
    expect((await (db.select(db.jugadores)..where((j) => j.id.equals(jugador.id))).getSingle()).equipo, 'BOS');
  });

  test('solo quedan protegidos los aceptados por la directiva de ese club', () {
    final p = PeticionTecnica(id: '1', tipo: TipoPeticionTecnica.imprescindible,
      equipo: 'DET', temporada: 1, fecha: DateTime(2026, 10), objetivo: 'Prueba',
      jugadorId: 10).resolver(MotivoPeticionTecnica.prioridadAceptada);
    final estado = EstadoEntrenadorUsuario(entrenadorId: 1, nombre: 'Prueba',
      inicio: InicioEntrenador.realista, equipo: 'DET', habilidades: HabilidadesEntrenador(),
      peticiones: [p]);
    expect(jugadoresImprescindibles(estado, 'DET', 1), {10});
    expect(jugadoresImprescindibles(estado, 'BOS', 1), isEmpty);
    expect(jugadoresImprescindibles(estado, 'DET', 2), isEmpty);
  });
}
