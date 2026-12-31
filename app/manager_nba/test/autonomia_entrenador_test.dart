import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/autonomia_entrenador.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el técnico limita minutos y decide los tres roles', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await importarJugadoresSiHaceFalta(db);
    final plantilla = await (db.select(db.jugadores)
      ..where((j) => j.equipo.equals('DET'))).get();
    final base = generarRotacionAutomatica(plantilla);
    final sugerencia = [
      for (final f in base) f.copyWith(
        minutos: Value(f.esTitular.value ? 48 : 0),
        esEstrellaAtaque: const Value(false),
        esEstrellaDefensa: const Value(false),
        esSextoHombre: const Value(false),
      ),
    ];
    final efectiva = resolverSugerenciaRotacion(plantilla, sugerencia);
    expect(efectiva.length, 10);
    expect(efectiva.map((f) => f.jugadorId.value).toSet().length, 10);
    expect(efectiva.every((f) => f.minutos.value ==
      (f.esTitular.value ? 36 : 12)), isTrue);
    final ataque = efectiva.singleWhere((f) => f.esEstrellaAtaque.value);
    final defensa = efectiva.singleWhere((f) => f.esEstrellaDefensa.value);
    expect(ataque.jugadorId.value, isNot(defensa.jugadorId.value));
    expect(efectiva.singleWhere((f) => f.esSextoHombre.value).esTitular.value,
      isFalse);
    final propuestaValida = resolverSugerenciaRotacion(plantilla, base);
    expect(propuestaValida.map((f) => f.jugadorId.value),
      base.map((f) => f.jugadorId.value));

    final duplicada = [...base];
    duplicada[0] = duplicada[0].copyWith(jugadorId: duplicada[1].jugadorId);
    final rechazada = resolverSugerenciaRotacion(plantilla, duplicada);
    expect(rechazada.map((f) => f.jugadorId.value),
      base.map((f) => f.jugadorId.value));
  });
}
