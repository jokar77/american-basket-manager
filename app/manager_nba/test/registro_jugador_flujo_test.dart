import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/domain/franquicia_repository.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';
import 'package:manager_nba/domain/slots_repository.dart';

const identidad = IdentidadCarrera(
  apellido: 'Torres',
  dorsal: 7,
  posicion: 'PG',
  nacionalidad: 'ESP',
);

void main() {
  late AlmacenDeSlotsEnMemoria almacen;

  setUp(() {
    almacen = AlmacenDeSlotsEnMemoria();
    almacenDeSlots = almacen;
  });

  tearDown(() async {
    await almacen.cerrarTodo();
    almacenDeSlots = AlmacenDeSlotsEnDisco();
  });

  test('el menú rescata una carrera previa y no vuelve a contarla', () async {
    final db = abrirSlot(1);
    await crearPartidaCarrera(db, identidad, random: Random(3));
    expect((await leerRegistroJugadores(abrirAjustes())).carreras, isEmpty);
    await leerResumenDeSlot(1);
    await leerResumenDeSlot(1);
    expect((await leerRegistroJugadores(abrirAjustes())).carreras.length, 1);
  });

  test('borrar salva el legado incluso sin haber abierto el menú', () async {
    final db = abrirSlot(1);
    await crearPartidaCarrera(db, identidad, random: Random(3));
    await borrarSlot(1);
    expect(await almacen.existe(1), isFalse);
    final registro = await leerRegistroJugadores(abrirAjustes());
    expect(registro.carreras.single.apellido, 'Torres');
  });

  test('sobrescribir no reutiliza la identidad de la carrera anterior',
      () async {
    final db = abrirSlot(1);
    await crearPartidaCarrera(db, identidad, random: Random(3));
    await archivarJugadorDeRanura(db);
    final anterior = (await leerRegistroJugadores(abrirAjustes())).carreras.single;
    await nuevaFranquicia(db);
    await crearPartidaCarrera(db, identidad, random: Random(3));
    await leerResumenDeSlot(1);
    final registro = await leerRegistroJugadores(abrirAjustes());
    expect(registro.carreras.length, 2);
    expect(registro.carreras.map((r) => r.id).toSet().length, 2);
    expect(registro.carreras.any((r) => r.id == anterior.id), isTrue);
  });
}
