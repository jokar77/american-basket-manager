import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/data/importer/jugadores_importer.dart';
import 'package:manager_nba/domain/modo_carrera_repository.dart';
import 'package:manager_nba/domain/patrimonio_jugador_repository.dart';
import 'package:manager_nba/domain/progresion_repository.dart' show edadMaximaEnActivo;
import 'package:manager_nba/domain/salarios.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ni una carrera al máximo salarial permite comprar dos salas básicas', () {
    final maxTemporadas = edadMaximaEnActivo - edadDeDraft + 1;
    final maxSalarios = maxTemporadas * salarioMaximo;
    expect(maxSalarios, lessThan(2 * SalaMuseoJugador.precios.first));
  });

  test('calibración reproducible de seis carreras con ofertas de mayor salario', () async {
    final salarios = <int>[];
    final semillas = [11,23,37,42,71,99];
    final posiciones = ['PG','SG','SF','PF','C','PG'];
    for (var i = 0; i < semillas.length; i++) {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      try {
        final rng = Random(semillas[i]);
        await importarJugadoresSiHaceFalta(db);
        await crearPartidaCarrera(db, IdentidadCarrera(
            apellido: 'Prueba', dorsal: 7, posicion: posiciones[i], nacionalidad: 'ESP'),
            random: rng);
        await elegirOrganizacionJuvenil(db, ofertasJuvenilesIniciales('ESP').first);
        for (var edad = edadInicialCarrera; edad < edadDeDraft; edad++) {
          await avanzarTemporadaJuvenil(db, random: rng);
        }
        await entrarAlDraft(db, random: rng);
        var retirado = false;
        for (var edad = edadDeDraft; edad <= edadMaximaEnActivo; edad++) {
          final r = await avanzarTemporadaNba(db, random: rng);
          if (r.seRetira) {
            retirado = true;
            break;
          }
          final ofertas = [r.ofertaQuedarse, ...r.ofertasDeTraspaso];
          final mejor = ofertas.reduce((a,b) => a.salario >= b.salario ? a : b);
          await elegirEquipoTemporada(db, mejor);
        }
        expect(retirado, isTrue);
        final extras = await leerExtrasDeCarrera(db);
        final bruto = extras.gananciasTotales;
        salarios.add(bruto);
        expect(bruto, greaterThan(0));
        expect(bruto, lessThan(2 * SalaMuseoJugador.precios.first));
        stdout.writeln('CALIBRACION_JUGADOR semilla=${semillas[i]} posicion=${posiciones[i]} salarios=$bruto');
      } finally {
        await db.close();
      }
    }
    salarios.sort();
    final mediana = (salarios[2] + salarios[3]) / 2;
    stdout.writeln('CALIBRACION_JUGADOR mediana=$mediana min=${salarios.first} max=${salarios.last}');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
