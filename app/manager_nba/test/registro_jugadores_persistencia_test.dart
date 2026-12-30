import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';

const identidad = IdentidadCarrera(
  apellido: 'Torres',
  dorsal: 7,
  posicion: 'PG',
  nacionalidad: 'ESP',
);

ResumenJugadorGlobal foto(String id, int puntos,
        {int temporadas = 5, bool retirado = false}) =>
    ResumenJugadorGlobal(
      id: id,
      apellido: 'Torres',
      posicion: 'PG',
      nacionalidad: 'ESP',
      edad: 25,
      temporadas: temporadas,
      puntos: puntos,
      ganancias: 1200000000,
      retirado: retirado,
    );

void main() {
  test('el registro compartido persiste tras cerrar y volver a abrir', () async {
    final carpeta = await Directory.systemTemp.createTemp('abm_jugador_');
    final archivo = File('${carpeta.path}/ajustes.sqlite');
    AppDatabase abrir() => AppDatabase.forTesting(NativeDatabase(archivo));
    var compartida = abrir();
    try {
      await guardarResumenJugadorGlobal(compartida, foto('primero', 60000));
      await guardarResumenJugadorGlobal(compartida, foto('primero', 60000));
      await guardarResumenJugadorGlobal(compartida, foto('segundo', 50000));
      await compartida.close();
      compartida = abrir();
      final registro = await leerRegistroJugadores(compartida);
      expect(registro.total(MetricaLogroJugador.puntos), 110000);
      expect(registro.total(MetricaLogroJugador.ganancias), 2400000000);
      expect(registro.carreras.length, 2);
    } finally {
      await compartida.close();
      await carpeta.delete(recursive: true);
    }
  });

  test('la migración desde 35 conserva una carrera que ya existía', () async {
    final carpeta = await Directory.systemTemp.createTemp('abm_migracion_');
    final archivo = File('${carpeta.path}/partida.sqlite');
    AppDatabase abrir() => AppDatabase.forTesting(NativeDatabase(archivo));
    var partida = abrir();
    final compartida = AppDatabase.forTesting(NativeDatabase.memory());
    try {
      await crearPartidaCarrera(partida, identidad, random: Random(4));
      // Reproduce el esquema anterior sin tocar ningún fichero del usuario.
      await partida.customStatement('DROP TABLE identidad_jugador_global');
      await partida.customStatement('DROP TABLE registro_jugador_global');
      await partida.customStatement('PRAGMA user_version = 35');
      await partida.close();
      partida = abrir();
      final resumen = await sincronizarProgresoJugador(partida, compartida);
      expect(resumen?.apellido, 'Torres');
      expect(resumen?.edad, 16);
      expect((await leerRegistroJugadores(compartida)).carreras.length, 1);
    } finally {
      await partida.close();
      await compartida.close();
      await carpeta.delete(recursive: true);
    }
  });

  test('una foto anterior no resta puntos ni deshace el retiro', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    try {
      await guardarResumenJugadorGlobal(
          db, foto('A', 45000, temporadas: 15, retirado: true));
      await guardarResumenJugadorGlobal(db, foto('A', 35000));
      final registro = await leerRegistroJugadores(db);
      expect(registro.total(MetricaLogroJugador.puntos), 45000);
      expect(registro.leyendas.length, 1);
    } finally {
      await db.close();
    }
  });

  test('borrar y reutilizar una ranura no elimina ni duplica el registro',
      () async {
    final carpeta = await Directory.systemTemp.createTemp('abm_ranura_');
    final archivo = File('${carpeta.path}/ranura.sqlite');
    final compartida = AppDatabase.forTesting(NativeDatabase.memory());
    AppDatabase abrir() => AppDatabase.forTesting(NativeDatabase(archivo));
    var partida = abrir();
    try {
      expect(await sincronizarProgresoJugador(partida, compartida), isNull);
      await crearPartidaCarrera(partida, identidad, random: Random(4));
      final primera = (await sincronizarProgresoJugador(partida, compartida))!;
      final relectura = (await sincronizarProgresoJugador(partida, compartida))!;
      expect(relectura.id, primera.id);
      await partida.close();
      partida = abrir();
      expect((await sincronizarProgresoJugador(partida, compartida))!.id,
          primera.id);
      await partida.close();
      await archivo.delete();
      partida = abrir();
      await crearPartidaCarrera(partida, identidad, random: Random(4));
      final segunda = (await sincronizarProgresoJugador(partida, compartida))!;
      expect(segunda.id, isNot(primera.id));
      final registro = await leerRegistroJugadores(compartida);
      expect(registro.carreras.length, 2);
      expect(registro.leyendas, isEmpty);
    } finally {
      await partida.close();
      await compartida.close();
      await carpeta.delete(recursive: true);
    }
  });
}
