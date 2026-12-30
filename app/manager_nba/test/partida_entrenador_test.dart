import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/entrenadores_importer.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/entrenador_usuario_repository.dart';
import 'package:manager_nba/domain/entrenadores_repository.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:manager_nba/domain/partida_entrenador.dart';
import 'package:manager_nba/domain/modo_entrenador_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('las ofertas se basan en la fuerza de esta liga, no en nombres', () {
    final medias = {
      for (var i = 0; i < 30; i++) 'E$i': 90.0 - i,
    };
    expect(ofertasIniciales(medias, InicioEntrenador.libre), hasLength(30));
    expect(
      ofertasIniciales(medias, InicioEntrenador.realista).map((o) => o.equipo),
      ['E29', 'E28', 'E27', 'E26'],
    );
    final retos = ofertasIniciales(medias, InicioEntrenador.retos);
    expect(retos.map((o) => o.equipo), ['E29', 'E28', 'E27']);
    expect(retos.map((o) => o.plazo), everyElement(inInclusiveRange(2, 3)));
    expect(ofertasIniciales(medias, InicioEntrenador.emergencia), isEmpty);
  });

  test('al empezar un reto se genera la liga y el usuario ocupa su banquillo',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await importarJugadoresSiHaceFalta(db);
    await importarEntrenadoresSiHaceFalta(db);
    final medias = await mediasFranquiciasParaEntrenador(db);
    expect(medias, hasLength(30));
    final oferta = ofertasIniciales(medias, InicioEntrenador.retos).first;
    final habilidades = HabilidadesEntrenador({
      for (final g in GrupoHabilidad.values)
        HabilidadEntrenador.values.firstWhere((h) => h.grupo == g): 3,
    }).mejorar(HabilidadEntrenador.labia);
    final estado = await crearCarreraEntrenador(
      db, nombre: 'Prueba', inicio: InicioEntrenador.retos,
      habilidades: habilidades, equipo: oferta.equipo,
    );
    expect(estado.equipo, oferta.equipo);
    expect(await leerEquipoFranquicia(db), oferta.equipo);
    expect((await leerEntrenadorDe(db, oferta.equipo))!.id, estado.entrenadorId);
    expect(await leerRotacion(db), hasLength(10));
    expect(await db.select(db.resultadoTemporada).get(), hasLength(30));
  });

  test('la identidad persiste, cobra una vez y no pertenece al mercado',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await leerEntrenadorUsuario(db), isNull);
    final id = await db.into(db.entrenadores).insert(
          EntrenadoresCompanion.insert(
            nombreFicticio: 'Prueba',
            nombreReal: '',
            equipo: 'FA',
            edad: 35,
            atrAtaque: 65,
            atrDefensa: 65,
            atrDesarrollo: 65,
          ),
        );
    final inicial = EstadoEntrenadorUsuario(
      entrenadorId: id,
      nombre: 'Prueba',
      inicio: InicioEntrenador.libre,
      equipo: 'BOS',
      habilidades: HabilidadesEntrenador(),
      objetivoVictorias: 40,
    );
    await guardarEntrenadorUsuario(db, inicial);
    expect((await leerEntrenadorUsuario(db))!.aJson(), inicial.aJson());
    expect(await leerEntrenadoresLibres(db), isEmpty);
    await premiarTemporadaEntrenador(db, temporada: 1, victorias: 48);
    await premiarTemporadaEntrenador(db, temporada: 1, victorias: 48);
    expect((await leerEntrenadorUsuario(db))!.puntosDisponibles, 5);
    final mejorado =
        await mejorarHabilidadUsuario(db, HabilidadEntrenador.tiroExterior);
    expect(mejorado.puntosDisponibles, 4);
    expect(mejorado.habilidades.nivel(HabilidadEntrenador.tiroExterior), 1);
    expect((await db.select(db.entrenadores).getSingle()).atrAtaque, greaterThan(65));
    await nuevaFranquicia(db);
    expect(await leerEntrenadorUsuario(db), isNull);
  });
}
