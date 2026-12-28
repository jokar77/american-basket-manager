import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'draft_repository.dart';
import 'franquicia_repository.dart';
import 'nueva_temporada_repository.dart';
import 'progresion_repository.dart';
import 'traspasos_cpu_repository.dart';

/// Los pasos del cambio de temporada que pasan por pantalla, en su orden.
///
/// Se guardan por NOMBRE en la base: se pueden añadir pasos nuevos o
/// cambiarlos de sitio sin romper un verano a medias, pero no renombrarlos.
enum PasoDelVerano {
  retirados,
  hallDeLaFama,
  camisetas,
  patrocinadores,
  renovaciones,
  draft,
  // A partir de aquí la temporada nueva ya está generada
  // (`finalizarPretemporada`), aunque tu mercado siga abierto.
  entrenador,
  agenciaLibre,
  pretemporada;

  bool get temporadaYaGenerada => index > draft.index;
}

/// Un cambio de temporada empezado y sin terminar.
class VeranoPendiente {
  final PasoDelVerano paso;
  final CierreDeTemporada cierre;

  /// Solo existe con la temporada nueva ya generada.
  final ResumenPretemporada? resumen;

  const VeranoPendiente({
    required this.paso,
    required this.cierre,
    this.resumen,
  });
}

/// El verano que se quedó a medias, o null si no hay ninguno.
///
/// Es lo que impide cerrar el mismo año dos veces: el cambio de temporada
/// son varios minutos de pantallas, y si la app se cierra por el camino hay
/// que volver al paso en el que ibas, no envejecer a la liga otra vez.
Future<VeranoPendiente?> leerVeranoPendiente(AppDatabase db) async {
  final fila = await (db.select(db.veranoEnCurso)
        ..where((t) => t.id.equals(0)))
      .getSingleOrNull();
  if (fila == null) return _rescatarVeranoSinApuntar(db);

  return VeranoPendiente(
    paso: PasoDelVerano.values.byName(fila.paso),
    cierre: _cierreDesde(jsonDecode(fila.cierre) as Map<String, dynamic>),
    resumen: fila.resumen == null
        ? null
        : _resumenDesde(jsonDecode(fila.resumen!) as Map<String, dynamic>),
  );
}

/// Las partidas interrumpidas ANTES de que existiera `VeranoEnCurso` no
/// tienen fila, pero sí un draft del año que viene a medias: eso solo pasa
/// con la temporada ya cerrada. Se retoman en los patrocinadores; quién se
/// retiró ya no se puede volver a contar, pero la liga no envejece dos veces.
Future<VeranoPendiente?> _rescatarVeranoSinApuntar(AppDatabase db) async {
  final draft = await leerDraftEnCurso(db);
  if (draft == null) return null;
  final equipo = await leerEquipoFranquicia(db);
  if (equipo == null) return null;
  final temporada = await leerTemporada(db);
  if (draft.anioDraft != temporada.anioInicio + 1) return null;

  final cierre = CierreDeTemporada(
    equipoUsuario: equipo,
    temporadaCerrada: temporada.numero,
    anioDraft: draft.anioDraft,
    cambios: const [],
    nuevosEnHallDeLaFama: const [],
  );
  await apuntarCierre(db, cierre, paso: PasoDelVerano.patrocinadores);
  return VeranoPendiente(paso: PasoDelVerano.patrocinadores, cierre: cierre);
}

/// Deja constancia de que el año está cerrado. Va en la misma transacción
/// que el cierre: o están las dos cosas, o ninguna.
Future<void> apuntarCierre(
  AppDatabase db,
  CierreDeTemporada cierre, {
  PasoDelVerano paso = PasoDelVerano.retirados,
}) =>
    db.into(db.veranoEnCurso).insertOnConflictUpdate(
          VeranoEnCursoCompanion.insert(
            id: const Value(0),
            paso: paso.name,
            cierre: jsonEncode(_cierreAJson(cierre)),
            resumen: const Value(null),
          ),
        );

/// Lo mismo al generar la temporada nueva.
Future<void> apuntarPretemporada(
  AppDatabase db,
  ResumenPretemporada resumen,
) =>
    (db.update(db.veranoEnCurso)..where((t) => t.id.equals(0))).write(
      VeranoEnCursoCompanion(
        paso: Value(PasoDelVerano.entrenador.name),
        resumen: Value(jsonEncode(_resumenAJson(resumen))),
      ),
    );

/// Apunta cuál es el siguiente paso por enseñar.
Future<void> avanzarVerano(AppDatabase db, PasoDelVerano paso) =>
    (db.update(db.veranoEnCurso)..where((t) => t.id.equals(0)))
        .write(VeranoEnCursoCompanion(paso: Value(paso.name)));

/// El verano ha terminado: ya no hay nada que retomar.
Future<void> terminarVerano(AppDatabase db) =>
    db.delete(db.veranoEnCurso).go();

// ---------------------------------------------------------------------------
// A JSON y de vuelta
// ---------------------------------------------------------------------------

List<T> _lista<T>(Object? json, T Function(Map<String, dynamic>) desde) => [
      for (final e in json! as List<dynamic>) desde(e as Map<String, dynamic>),
    ];

Map<String, dynamic> _cierreAJson(CierreDeTemporada c) => {
      'equipoUsuario': c.equipoUsuario,
      'temporadaCerrada': c.temporadaCerrada,
      'anioDraft': c.anioDraft,
      'cambios': c.cambios.map(_cambioAJson).toList(),
      'hall': c.nuevosEnHallDeLaFama.map((m) => m.toJson()).toList(),
      'camisetas': c.nuevasCamisetasRetiradas.map((m) => m.toJson()).toList(),
    };

CierreDeTemporada _cierreDesde(Map<String, dynamic> j) => CierreDeTemporada(
      equipoUsuario: j['equipoUsuario'] as String,
      temporadaCerrada: j['temporadaCerrada'] as int,
      anioDraft: j['anioDraft'] as int,
      cambios: _lista(j['cambios'], _cambioDesde),
      nuevosEnHallDeLaFama: _lista(j['hall'], MiembroHallDeLaFama.fromJson),
      nuevasCamisetasRetiradas:
          _lista(j['camisetas'], CamisetaRetirada.fromJson),
    );

Map<String, dynamic> _resumenAJson(ResumenPretemporada r) => {
      'temporadaNueva': r.temporadaNueva,
      'anioInicio': r.anioInicio,
      'temporadaCerrada': r.temporadaCerrada,
      'retiradosPropios': r.retiradosPropios.map(_cambioAJson).toList(),
      'retiradosLiga': r.retiradosLiga.map(_cambioAJson).toList(),
      'progresan': r.progresanTuyos.map(_cambioAJson).toList(),
      'declinan': r.declinanTuyos.map(_cambioAJson).toList(),
      'tusRookies': r.tusRookies.map(_rookieAJson).toList(),
      'mejoresDelDraft': r.mejoresDelDraft.map(_rookieAJson).toList(),
      'hall': r.nuevosEnHallDeLaFama.map((m) => m.toJson()).toList(),
      'traspasos': r.traspasosDeLaLiga.map(_traspasoAJson).toList(),
    };

ResumenPretemporada _resumenDesde(Map<String, dynamic> j) =>
    ResumenPretemporada(
      temporadaNueva: j['temporadaNueva'] as int,
      anioInicio: j['anioInicio'] as int,
      temporadaCerrada: j['temporadaCerrada'] as int,
      retiradosPropios: _lista(j['retiradosPropios'], _cambioDesde),
      retiradosLiga: _lista(j['retiradosLiga'], _cambioDesde),
      progresanTuyos: _lista(j['progresan'], _cambioDesde),
      declinanTuyos: _lista(j['declinan'], _cambioDesde),
      tusRookies: _lista(j['tusRookies'], _rookieDesde),
      mejoresDelDraft: _lista(j['mejoresDelDraft'], _rookieDesde),
      nuevosEnHallDeLaFama: _lista(j['hall'], MiembroHallDeLaFama.fromJson),
      traspasosDeLaLiga: _lista(j['traspasos'], _traspasoDesde),
    );

Map<String, dynamic> _cambioAJson(CambioDeJugador c) => {
      'id': c.jugadorId,
      'nombre': c.nombre,
      'equipo': c.equipo,
      'antes': c.mediaAntes,
      'despues': c.mediaDespues,
      'seRetira': c.seRetira,
      'edad': c.edad,
    };

CambioDeJugador _cambioDesde(Map<String, dynamic> j) => CambioDeJugador(
      jugadorId: j['id'] as int,
      nombre: j['nombre'] as String,
      equipo: j['equipo'] as String,
      mediaAntes: j['antes'] as int,
      mediaDespues: j['despues'] as int,
      seRetira: j['seRetira'] as bool,
      edad: j['edad'] as int,
    );

Map<String, dynamic> _rookieAJson(RookieElegido r) => {
      'id': r.jugadorId,
      'nombre': r.nombre,
      'posicion': r.posicion,
      'equipo': r.equipo,
      'media': r.media,
      'potencial': r.potencial,
      'numero': r.numeroDeEleccion,
    };

RookieElegido _rookieDesde(Map<String, dynamic> j) => RookieElegido(
      jugadorId: j['id'] as int,
      nombre: j['nombre'] as String,
      posicion: j['posicion'] as String,
      equipo: j['equipo'] as String,
      media: j['media'] as int,
      potencial: j['potencial'] as int,
      numeroDeEleccion: j['numero'] as int,
    );

Map<String, dynamic> _traspasoAJson(TraspasoDeLaCpu t) => {
      'equipoA': t.equipoA,
      'equipoB': t.equipoB,
      'jugadorDeA': t.jugadorDeA,
      'jugadorDeB': t.jugadorDeB,
      'posicionDeA': t.posicionDeA,
      'posicionDeB': t.posicionDeB,
    };

TraspasoDeLaCpu _traspasoDesde(Map<String, dynamic> j) => TraspasoDeLaCpu(
      equipoA: j['equipoA'] as String,
      equipoB: j['equipoB'] as String,
      jugadorDeA: j['jugadorDeA'] as String,
      jugadorDeB: j['jugadorDeB'] as String,
      posicionDeA: j['posicionDeA'] as String,
      posicionDeB: j['posicionDeB'] as String,
    );
