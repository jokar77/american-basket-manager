import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/entrenadores_importer.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/entrenador_usuario_repository.dart';
import 'package:manager_nba/domain/entrenamiento_tecnico.dart';
import 'package:manager_nba/domain/entrenamiento_tecnico_repository.dart';
import 'package:manager_nba/domain/habilidades_entrenador.dart';
import 'package:manager_nba/domain/modo_entrenador_repository.dart';
import 'package:manager_nba/domain/partida_entrenador.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el trabajo específico progresa según habilidad, sin regalar media', () {
    final h = HabilidadesEntrenador({
      HabilidadEntrenador.entrenamientoDefensivo: 5,
      HabilidadEntrenador.desarrolloJuvenil: 3,
    });
    expect(planAutomatico(h), FocoEntrenamiento.defensa);
    expect(unidadesDeEntrenamiento(FocoEntrenamiento.defensa, h,
      individual: false, edad: 22), greaterThan(
        unidadesDeEntrenamiento(FocoEntrenamiento.defensa, HabilidadesEntrenador(),
          individual: false, edad: 22)));
    expect(unidadesDeEntrenamiento(FocoEntrenamiento.desarrolloJuvenil, h,
      individual: false, edad: 33), 0);
    expect(unidadesDeEntrenamiento(FocoEntrenamiento.recuperacion, h,
      individual: false, edad: 22), 0);
    expect(factorRecuperacion(h, const PlanEntrenamiento(general: FocoEntrenamiento.recuperacion), 1),
      inInclusiveRange(1.0, 1.02));
  });

  test('el plan se guarda y limita la mejora individual a dos puntos al año', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await importarJugadoresSiHaceFalta(db);
    await importarEntrenadoresSiHaceFalta(db);
    final habilidades = HabilidadesEntrenador({
      HabilidadEntrenador.labia: 4,
      HabilidadEntrenador.entrenamientoDefensivo: 3,
      HabilidadEntrenador.tiroExterior: 3,
      HabilidadEntrenador.defensaExterior: 3,
    });
    await crearCarreraEntrenador(db, nombre: 'Prueba', inicio: InicioEntrenador.libre,
      habilidades: habilidades, equipo: 'DET');
    final plantilla = await (db.select(db.jugadores)..where((j) => j.equipo.equals('DET'))).get();
    final objetivo = plantilla.firstWhere((j) => j.edad < 31 && j.atrDefensa <= 90 &&
      j.atrDefensa + 2 < (j.potencial > j.media ? j.potencial : j.media) + 10);
    await guardarPlanEntrenamiento(db, FocoEntrenamiento.defensa,
      {objetivo.id: FocoEntrenamiento.defensa});
    for (var i = 0; i < 82; i++) {
      await registrarEntrenamientoTrasPartido(db, 'DET', DateTime(2026, 10, 22).add(Duration(days: i * 2)));
    }
    final nuevo = await (db.select(db.jugadores)..where((j) => j.id.equals(objetivo.id))).getSingle();
    expect(nuevo.atrDefensa, objetivo.atrDefensa + 2);
    expect(nuevo.media, objetivo.media);
    expect(nuevo.potencial, objetivo.potencial);
    final plan = (await leerEntrenadorUsuario(db))!.entrenamiento;
    expect(plan.mejoras[objetivo.id], 2);
    expect(PlanEntrenamiento.desdeJson(plan.aJson()).aJson(), plan.aJson());
    await expectLater(guardarPlanEntrenamiento(db, FocoEntrenamiento.ataque,
      {for (final j in plantilla.take(4)) j.id: FocoEntrenamiento.ataque}), throwsArgumentError);
  });
}
