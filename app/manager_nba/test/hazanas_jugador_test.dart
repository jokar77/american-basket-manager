import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/data/database/app_database.dart';
import 'package:manager_nba/domain/progreso_global_jugador.dart';
import 'package:manager_nba/domain/progreso_global_jugador_repository.dart';

TemporadaMuseoJugador temporada(int n, String equipo, {
  bool anillo = false, bool copa = false, bool mvp = false,
  bool mvpFinales = false, bool lesionGrave = false, bool tripleDoble = false,
}) => TemporadaMuseoJugador(
  numero: n, equipo: equipo, puntos: 1000,
  asistencias: tripleDoble ? 600 : 100, rebotes: tripleDoble ? 600 : 100,
  partidos: 60, anillo: anillo, copa: copa, mvp: mvp, mvpFinales: mvpFinales,
  lesionGrave: lesionGrave,
);

ResumenJugadorGlobal carrera(String id, List<TemporadaMuseoJugador> temporadas, {
  bool retirado = false, bool hall = false, int? draft, int edad = 25,
  List<MedallaMuseoJugador> medallas = const [],
}) => ResumenJugadorGlobal(
  id: id, apellido: 'Torres', posicion: 'PG', nacionalidad: 'ESP',
  edad: edad, temporadas: temporadas.length, retirado: retirado,
  hallDeLaFama: hall, puestoDraft: draft,
  vitrinaTemporadas: temporadas, vitrinaMedallas: medallas,
);

void main() {
  test('las hazañas dependen de la temporada y del equipo, no solo los totales', () {
    final r = carrera('a', [
      temporada(1, 'A', anillo: true),
      temporada(2, 'A', anillo: true, lesionGrave: true),
      temporada(3, 'A', anillo: true, copa: true, mvp: true, mvpFinales: true),
      temporada(4, 'B', anillo: true),
      temporada(5, 'C', anillo: true, tripleDoble: true),
      temporada(6, 'A'),
    ], retirado: true, hall: true, draft: 45, edad: 40,
        medallas: const [MedallaMuseoJugador('mundial', 'oro', 2030)]);
    expect(hazanasDeJugador(r), containsAll([
      HazanaJugador.roboDraft, HazanaJugador.regreso, HazanaJugador.novatoCampeon,
      HazanaJugador.dinastia, HazanaJugador.tripleCorona, HazanaJugador.doblete,
      HazanaJugador.renacer, HazanaJugador.oro, HazanaJugador.longevidad,
      HazanaJugador.tripleDoble, HazanaJugador.tresCoronas,
    ]));
    expect(hazanasDeJugador(r), isNot(contains(HazanaJugador.lealtad)));
  });

  test('lealtad exige una carrera completa, y ganar tras una lesión requiere otro año', () {
    final base = List.generate(10, (i) => temporada(i + 1, 'A'));
    expect(hazanasDeJugador(carrera('a', base)), isNot(contains(HazanaJugador.lealtad)));
    expect(hazanasDeJugador(carrera('a', base, retirado: true)), contains(HazanaJugador.lealtad));
    final r = carrera('a', [
      temporada(1, 'A', lesionGrave: true, anillo: true),
      temporada(2, 'B', mvpFinales: true),
      temporada(3, 'C', mvp: false, anillo: true),
    ]);
    expect(hazanasDeJugador(r), contains(HazanaJugador.renacer));
    expect(hazanasDeJugador(r), isNot(contains(HazanaJugador.dinastia)));
    expect(hazanasDeJugador(r), isNot(contains(HazanaJugador.tripleCorona)));
    expect(hazanasDeJugador(carrera('x', [temporada(1, 'A', anillo: true, lesionGrave: true)])),
        isNot(contains(HazanaJugador.renacer)));
  });

  test('una foto vieja no inventa hazañas ni exige campos nuevos', () {
    final t = temporada(1, 'A', anillo: true).toJson()..remove('lesionGrave');
    expect(TemporadaMuseoJugador.fromJson(t).lesionGrave, isFalse);
    final r = carrera('a', []).toJson()..remove('vitrinaTemporadas');
    expect(hazanasDeJugador(ResumenJugadorGlobal.fromJson(r)), isEmpty);
  });

  test('el registro global cuenta personajes distintos y no repite avisos', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final primera = carrera('a', [temporada(1, 'A', anillo: true)]);
    expect(await guardarYContarLogrosJugador(db, primera), 2);
    expect(await guardarYContarLogrosJugador(db, primera), 0);
    for (var i = 0; i < 4; i++) {
      final r = carrera('b$i', [temporada(1, 'B', anillo: true)]);
      final n = await guardarYContarLogrosJugador(db, r);
      expect(n, i == 3 ? 2 : 1);
    }
    final registro = await leerRegistroJugadores(db);
    expect(recuentoHazanasJugador(registro)[HazanaJugador.novatoCampeon], 5);
  });
}
