import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'bandeja_entrenador.dart';
import 'calendario_repository.dart';
import 'entrenador_usuario_repository.dart';
import 'entrenadores_repository.dart' show recordDeEstaTemporada;
import 'franquicia_repository.dart';
import 'habilidades_entrenador.dart';
import 'lesiones_repository.dart';
import 'nueva_temporada_repository.dart';
import 'tipo_evento_temporada.dart';

/// Se consulta ANTES de avanzar otra semana. Así el aviso llega antes del
/// cierre, no cuando ya no se puede sugerir un refuerzo a la directiva.
Future<List<MensajeTecnico>> prepararMensajesDirectiva(
  AppDatabase db, DateTime desde, DateTime hasta,
) => db.transaction(() async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null || estado.equipo == null) return [];
  final equipo = estado.equipo!;
  final temporada = await leerTemporada(db);
  var bandeja = estado.bandeja;
  final nuevos = <MensajeTecnico>[];
  void recibir(TipoMensajeTecnico tipo, DateTime fecha) {
    final id = '${temporada.numero}:$equipo:${tipo.name}';
    if (bandeja.mensajes.any((m) => m.id == id)) return;
    final mensaje = MensajeTecnico(id: id, tipo: tipo, equipo: equipo,
        temporada: temporada.numero, fecha: fecha);
    bandeja = bandeja.recibir(mensaje);
    nuevos.add(mensaje);
  }
  recibir(TipoMensajeTecnico.bienvenida, desde);
  for (final e in await leerEventos(db)) {
    final tipo = switch (TipoEventoTemporada.desdeNombre(e.tipo)) {
      TipoEventoTemporada.finAgenciaLibre => TipoMensajeTecnico.agenciaLibre,
      TipoEventoTemporada.fechaLimiteTraspasos => TipoMensajeTecnico.traspasos,
      _ => null,
    };
    if (tipo == null || e.fecha.isBefore(desde)) continue;
    final aviso = e.fecha.subtract(const Duration(days: 10));
    // El lote puede detenerse antes de simular esta semana. Fecha el
    // mensaje cuando llega a la bandeja, nunca en un día aún no jugado.
    if (!aviso.isAfter(hasta)) recibir(tipo, desde);
  }
  if (nuevos.isNotEmpty) {
    await guardarEntrenadorUsuario(db, estado.copyWith(bandeja: bandeja));
  }
  return nuevos;
});

/// Cada ocho partidos se revisa el vestuario. No depende de cuántas veces
/// se pulse simular; no penaliza al lesionado por no jugar y no genera una
/// pregunta si no existe un motivo. Como máximo cinco conversaciones/año.
Future<MensajeTecnico?> revisarVestuarioTecnico(
  AppDatabase db, DateTime fecha,
) => db.transaction(() async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null || estado.equipo == null) return null;
  final equipo = estado.equipo!;
  final temporada = await leerTemporada(db);
  final record = await recordDeEstaTemporada(db, equipo);
  final jugados = record.victorias + record.derrotas;
  final b = estado.bandeja;
  final mismoEquipo = b.equipoRevision == equipo;
  final mismaTemporada = mismoEquipo && b.temporadaRevision == temporada.numero;
  final anteriores = mismaTemporada ? b.partidosRevision : 0;
  if (jugados - anteriores < 8) return null;
  final plantilla = await (db.select(db.jugadores)
    ..where((j) => j.equipo.equals(equipo) & j.retirado.equals(false))).get();
  plantilla.sort((a, b) => b.media.compareTo(a.media));
  final rotacion = {for (final r in await leerRotacion(db)) r.jugadorId: r};
  final fuera = await jugadoresFueraDeJuegoEn(db, fecha);
  final ultimoEvento = mismaTemporada ? b.partidoUltimoEvento : 0;
  final victoriasPrevias = mismaTemporada ? b.victoriasRevision : 0;
  final buenos = record.victorias - victoriasPrevias >=
      (jugados - anteriores) / 2;
  final relaciones = <int, RelacionTecnica>{};
  final descontentos = <Jugador>[];
  final estrellas = <int>{};
  for (final (i, j) in plantilla.indexed) {
    final r = rotacion[j.id];
    final estrella = i < 2 || r?.esEstrellaAtaque == true || r?.esEstrellaDefensa == true;
    if (estrella) estrellas.add(j.id);
    final esperados = estrella ? 30 : i < 5 ? 24 : i < 10 ? 14 : 0;
    final previa = mismoEquipo ? b.relacionDe(j.id) : const RelacionTecnica();
    final nueva = fuera.contains(j.id) ? previa : revisarRelacion(
      previa: previa, minutos: r?.minutos ?? 0, esperados: esperados,
      buenosResultados: buenos, estrella: estrella,
      liderazgo: estado.habilidades.nivel(HabilidadEntrenador.liderazgo),
    );
    relaciones[j.id] = nueva;
    if (!fuera.contains(j.id) && nueva.satisfaccion <= 48) descontentos.add(j);
  }
  // Una estrella descontenta tiene más peso que el último suplente.
  final influencia = descontentos.where((j) => estrellas.contains(j.id)).length;
  final confianza = (estado.confianza - (influencia > 0 && !buenos ? 2 : 0)).clamp(0, 100);
  var nueva = b.copiar(relaciones: relaciones, equipoRevision: equipo,
    temporadaRevision: temporada.numero, partidosRevision: jugados,
    victoriasRevision: record.victorias, partidoUltimoEvento: ultimoEvento);
  final anterioresEventos = b.mensajes.where((m) =>
      m.temporada == temporada.numero && const {
        TipoMensajeTecnico.minutos, TipoMensajeTecnico.pelea,
        TipoMensajeTecnico.critica, TipoMensajeTecnico.prensa,
        TipoMensajeTecnico.pideTraspaso, TipoMensajeTecnico.noRenueva,
      }.contains(m.tipo)).toList();
  MensajeTecnico? mensaje;
  if (jugados >= 16 && jugados - ultimoEvento >= 12 && anterioresEventos.length < 5) {
    final historial = anterioresEventos.where((m) => m.equipo == equipo).toList();
    final incidente = elegirIncidenteVestuario(
      relaciones: relaciones, disponibles: descontentos.map((j) => j.id).toList(),
      estrellas: estrellas, historial: historial, buenosResultados: buenos,
    );
    final salida = elegirSalidaVestuario(
      relaciones: relaciones, historial: historial, jugados: jugados,
      buenosResultados: buenos,
      contratos: {for (final j in descontentos) j.id: j.aniosContrato},
    );
    TipoMensajeTecnico? tipo;
    List<Jugador> protagonistas = [];
    if (salida != null) {
      tipo = salida.tipo;
      protagonistas = [descontentos.firstWhere((j) => j.id == salida.jugador)];
    } else if (incidente != null) {
      tipo = incidente.tipo;
      protagonistas = [
        for (final id in incidente.jugadores)
          descontentos.firstWhere((j) => j.id == id),
      ];
    } else if (jugados >= 24 && buenos && record.victorias - victoriasPrevias >=
        jugados - anteriores - 1 &&
        !anterioresEventos.any((m) => m.tipo == TipoMensajeTecnico.prensa)) {
      tipo = TipoMensajeTecnico.prensa;
    }
    if (tipo != null) {
      mensaje = MensajeTecnico(
        id: '${temporada.numero}:$equipo:${tipo.name}:$jugados',
        tipo: tipo, equipo: equipo, temporada: temporada.numero, fecha: fecha,
        jugadores: protagonistas.map((j) => j.id).toList(),
        nombres: protagonistas.map((j) => j.nombreFicticio).toList(),
      );
      nueva = nueva.recibir(mensaje).copiar(partidoUltimoEvento: jugados);
    }
  }
  await guardarEntrenadorUsuario(db, estado.copyWith(bandeja: nueva, confianza: confianza));
  return mensaje;
});

Future<void> registrarMensajeLaboral(AppDatabase db, String equipo,
    DateTime fecha, TipoMensajeTecnico tipo) => db.transaction(() async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null) return;
  final temporada = await leerTemporada(db);
  final mensaje = MensajeTecnico(
    id: '${temporada.numero}:$equipo:${tipo.name}:${fecha.toIso8601String()}',
    tipo: tipo, equipo: equipo, temporada: temporada.numero, fecha: fecha,
  );
  await guardarEntrenadorUsuario(db, estado.copyWith(bandeja: estado.bandeja.recibir(mensaje)));
});

Future<void> leerMensajeTecnico(AppDatabase db, String id) => db.transaction(() async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null) return;
  await guardarEntrenadorUsuario(db, estado.copyWith(bandeja: estado.bandeja.copiar(
    mensajes: [for (final m in estado.bandeja.mensajes)
      m.id == id ? m.copiar(leido: true) : m],
  )));
});

Future<void> responderMensajeTecnico(AppDatabase db, String id, int opcion) =>
    db.transaction(() async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null || opcion < 0 || opcion > 1) return;
  final temporada = await leerTemporada(db);
  final b = estado.bandeja;
  final m = b.mensajes.where((m) => m.id == id).firstOrNull;
  if (m == null || !m.requiereRespuesta || m.respuesta != null ||
      m.equipo != estado.equipo || m.temporada != temporada.numero ||
      b.avisoSuperado(m)) {
    return;
  }
  if (m.tipo == TipoMensajeTecnico.traspasos &&
      await haPasadoFechaLimite(db, m.equipo, TipoEventoTemporada.fechaLimiteTraspasos)) {
    return;
  }
  if (m.tipo == TipoMensajeTecnico.agenciaLibre &&
      await haPasadoFechaLimite(db, m.equipo, TipoEventoTemporada.finAgenciaLibre)) {
    return;
  }
  // Una petición de mercado se conserva como respuesta, no se convierte
  // en un fichaje automático. Su trámite llega con el director deportivo.
  final plantilla = await (db.select(db.jugadores)
    ..where((j) => j.equipo.equals(m.equipo))).get();
  final ids = plantilla.map((j) => j.id).toSet();
  final relaciones = Map<int, RelacionTecnica>.of(b.relaciones);
  for (final (i, id) in m.jugadores.indexed) {
    if (!ids.contains(id)) continue;
    relaciones[id] = responderVestuario(b.relacionDe(id), m.tipo, opcion, segundo: i > 0);
  }
  final confianza = m.tipo == TipoMensajeTecnico.prensa
      ? (estado.confianza + (opcion == 0 ? 2 : -1)).clamp(0, 100)
      : estado.confianza;
  await guardarEntrenadorUsuario(db, estado.copyWith(confianza: confianza,
    bandeja: b.copiar(relaciones: relaciones, mensajes: [
      for (final a in b.mensajes) a.id == id ? a.copiar(leido: true, respuesta: opcion) : a,
    ]),
  ));
});

Future<void> guardarPausasTecnico(AppDatabase db, {bool? mercado, bool? graves}) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      if (estado == null) return;
      await guardarEntrenadorUsuario(db, estado.copyWith(bandeja: estado.bandeja.copiar(
        pausarMercado: mercado, pausarGraves: graves,
      )));
    });
