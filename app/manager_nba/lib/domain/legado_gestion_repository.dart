import 'dart:convert';

import 'package:sim_engine/sim_engine.dart' as sim;

import '../data/database/app_database.dart';
import 'entrenador_usuario_repository.dart';
import 'franquicia_repository.dart';
import 'nueva_temporada_repository.dart';

const limiteTemporadasGestion = 25;

enum CategoriaLegado { partidos, puntos, asistencias, rebotes }

class JugadorLegado {
  final String id;
  final String nombre;
  final int partidos;
  final int puntos;
  final int asistencias;
  final int rebotes;

  const JugadorLegado(this.id, this.nombre, this.partidos, this.puntos,
      this.asistencias, this.rebotes);

  int total(CategoriaLegado categoria) => switch (categoria) {
    CategoriaLegado.partidos => partidos,
    CategoriaLegado.puntos => puntos,
    CategoriaLegado.asistencias => asistencias,
    CategoriaLegado.rebotes => rebotes,
  };
}

class LegadoGestion {
  final String? nombreEntrenador;
  final int temporadas;
  final int victorias;
  final int derrotas;
  final int titulos;
  final int copas;
  final Set<String> equipos;
  final List<JugadorLegado> jugadores;
  final int mejorRacha;
  final int primeraTemporadaRegistrada;

  const LegadoGestion({
    required this.nombreEntrenador, required this.temporadas,
    required this.victorias, required this.derrotas, required this.titulos,
    required this.copas, required this.equipos, required this.jugadores,
    required this.mejorRacha, required this.primeraTemporadaRegistrada,
  });

  List<JugadorLegado> top(CategoriaLegado categoria) {
    final orden = jugadores.where((j) => j.total(categoria) > 0).toList()
      ..sort((a, b) {
        final porTotal = b.total(categoria).compareTo(a.total(categoria));
        return porTotal != 0 ? porTotal : a.id.compareTo(b.id);
      });
    return orden.take(5).toList();
  }
}

/// Guarda únicamente partidos efectivamente disputados bajo el usuario,
/// incluso si se incorpora a mitad de temporada o un jugador es traspasado.
/// La clave evita doblar un partido al reintentar una operación.
Future<void> registrarPartidoLegado(
  AppDatabase db, {
  required String clave,
  required sim.Boxscore boxscore,
  String? propietario,
  String? equipoCampeon,
  String? titulo,
}) async {
  final entrenador = await leerEntrenadorUsuario(db);
  final equipo = entrenador == null
      ? await leerEquipoFranquicia(db) : entrenador.equipo;
  if (equipo == null || (propietario != null && propietario != equipo)) return;
  final local = boxscore.equipoLocal == equipo;
  if (!local && boxscore.equipoVisitante != equipo) return;
  final temporada = await leerTemporada(db);
  final puntos = local ? boxscore.marcadorLocal : boxscore.marcadorVisitante;
  final enContra = local ? boxscore.marcadorVisitante : boxscore.marcadorLocal;
  final stats = local ? boxscore.statsLocal : boxscore.statsVisitante;
  final json = jsonEncode([
    for (final s in stats)
      if (s.minutos > 0)
        [s.jugadorId, s.nombreFicticio, s.puntos, s.asistencias, s.rebotes],
  ]);
  await db.customStatement(
    'INSERT OR IGNORE INTO legado_gestion '
    '(temporada, clave, equipo, ganado, titulo, jugadores) '
    'VALUES (?, ?, ?, ?, ?, ?)',
    [temporada.numero, clave, equipo, puntos > enContra ? 1 : 0,
      equipoCampeon == equipo ? titulo : null, json],
  );
}

/// Las partidas antiguas no contienen boxscores de todos sus encuentros:
/// no se les inventan estadísticas retroactivamente.
Future<LegadoGestion> leerLegadoGestion(AppDatabase db) async {
  final entrenador = await leerEntrenadorUsuario(db);
  final temporada = await leerTemporada(db);
  final filas = await db.customSelect(
    'SELECT * FROM legado_gestion ORDER BY id',
  ).get();
  final equipos = <String>{};
  final jugadores = <String, JugadorLegado>{};
  var victorias = 0, titulos = 0, copas = 0, racha = 0, mejor = 0;
  var primera = temporada.numero;
  String? clubAnterior;
  int? temporadaAnterior;
  for (final f in filas) {
    final anio = f.read<int>('temporada');
    if (anio < primera) primera = anio;
    final equipo = f.read<String>('equipo');
    equipos.add(equipo);
    if (clubAnterior != equipo || temporadaAnterior != anio) racha = 0;
    clubAnterior = equipo;
    temporadaAnterior = anio;
    if (f.read<int>('ganado') == 1) {
      victorias++;
      racha++;
      if (racha > mejor) mejor = racha;
    } else {
      racha = 0;
    }
    final titulo = f.readNullable<String>('titulo');
    if (titulo == 'liga') titulos++;
    if (titulo == 'copa') copas++;
    final lista = jsonDecode(f.read<String>('jugadores')) as List;
    for (final entrada in lista) {
      final s = entrada as List;
      final id = s[0] as String;
      final anterior = jugadores[id];
      jugadores[id] = JugadorLegado(id, s[1] as String,
        (anterior?.partidos ?? 0) + 1,
        (anterior?.puntos ?? 0) + (s[2] as int),
        (anterior?.asistencias ?? 0) + (s[3] as int),
        (anterior?.rebotes ?? 0) + (s[4] as int));
    }
  }
  return LegadoGestion(
    nombreEntrenador: entrenador?.nombre,
    temporadas: temporada.numero,
    victorias: victorias, derrotas: filas.length - victorias,
    titulos: titulos, copas: copas, equipos: equipos,
    jugadores: jugadores.values.toList(), mejorRacha: mejor,
    primeraTemporadaRegistrada: primera,
  );
}
