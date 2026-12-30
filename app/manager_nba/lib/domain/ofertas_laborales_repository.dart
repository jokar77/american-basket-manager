import 'dart:math';

import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'carrera_laboral_entrenador.dart';
import 'entrenador_usuario_repository.dart';
import 'entrenadores_repository.dart';
import 'equipos_especiales.dart';
import 'franquicia_repository.dart';
import 'nueva_temporada_repository.dart';
import 'partida_entrenador.dart';

/// Solo el verano, y exactamente las ofertas persistidas durante el cierre.
/// Null significa quedarse sin trabajo voluntariamente o al no continuar.
Future<EstadoEntrenadorUsuario> resolverOfertaLaboral(
  AppDatabase db,
  String? equipo,
) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      if (estado == null ||
          estado.temporadaOfertas <= estado.temporadaDecisionLaboral) {
        throw StateError('No hay decision laboral pendiente');
      }
      final temporada = await leerTemporada(db);
      if (temporada.numero != estado.temporadaOfertas) {
        throw StateError('Todavia no ha empezado la pretemporada');
      }
      final oferta = estado.ofertasLaborales
          .where((o) => o.equipo == equipo)
          .firstOrNull;
      if (equipo != null && oferta == null) {
        throw ArgumentError('No existe una oferta de ese equipo');
      }
      if (oferta != null && !oferta.continuidad &&
          await leerEntrenadorDe(db, oferta.equipo) != null) {
        throw StateError('El puesto ya no esta vacante');
      }

      // No se arrastra un finiquito del club anterior: en verano el cambio
      // elegido por el tecnico no penaliza al usuario.
      await (db.update(db.entrenadores)
            ..where((e) => e.id.equals(estado.entrenadorId)))
          .write(EntrenadoresCompanion(
        equipo: Value(oferta?.equipo ?? equipoAgenciaLibre),
        salario: Value(oferta?.salario ?? 0),
        aniosContrato: Value(oferta?.anios ?? 0),
        equipoQuePagaFiniquito: const Value(null),
        aniosDeFiniquito: const Value(0),
      ));

      if (oferta != null && oferta.equipo != estado.equipo) {
        await (db.update(db.franquicia)..where((t) => t.id.equals(0)))
            .write(FranquiciaCompanion(
          equipo: Value(oferta.equipo),
          estilo: const Value(null),
        ));
        await db.delete(db.rotacionJugador).go();
        await asegurarRotacion(db, oferta.equipo);
      }
      final nuevo = estado.copyWith(
        equipo: oferta?.equipo,
        sinEquipo: oferta == null,
        confianza: oferta?.continuidad == true ? estado.confianza : 60,
        objetivoVictorias: oferta?.objetivo ?? 0,
        temporadaLimiteObjetivo: oferta?.continuidad == true &&
                estado.temporadaLimiteObjetivo >= temporada.numero
            ? estado.temporadaLimiteObjetivo
            : temporada.numero,
        temporadaDecisionLaboral: estado.temporadaOfertas,
        ofertasLaborales: const [],
        bonusObjetivo: 0,
        temporadaRevisionLaboral: temporada.numero,
        partidosUltimaRevision: 0,
        partidoAvisoDirectiva: 0,
      );
      await guardarEntrenadorUsuario(db, nuevo);
      await cubrirBanquillosTrasOferta(db);
      return nuevo;
    });

Future<bool> puedeNegociarObjetivoEntrenador(AppDatabase db) async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null || estado.equipo == null) return false;
  final temporada = await leerTemporada(db);
  if (estado.temporadaObjetivoNegociado == temporada.numero) return false;
  final record = await recordDeEstaTemporada(db, estado.equipo!);
  return record.victorias + record.derrotas == 0;
}

/// Se acepta una sola vez antes del primer partido de la temporada. La
/// directiva permite variar como mucho tres victorias, con margen salarial
/// visible y sin mover el tope de los rivales.
Future<EstadoEntrenadorUsuario> negociarObjetivoEntrenador(
  AppDatabase db,
  int diferencia,
) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      final temporada = await leerTemporada(db);
      if (estado == null || estado.equipo == null ||
          estado.temporadaObjetivoNegociado == temporada.numero ||
          diferencia.abs() > maximoAjusteObjetivo) {
        throw StateError('No se puede negociar el objetivo');
      }
      final record = await recordDeEstaTemporada(db, estado.equipo!);
      if (record.victorias + record.derrotas > 0) {
        throw StateError('La temporada ya ha empezado');
      }
      final nuevo = estado.copyWith(
        objetivoVictorias: (estado.objetivoVictorias + diferencia).clamp(0, 82),
        bonusObjetivo: margenPorObjetivo(diferencia),
        temporadaObjetivoNegociado: temporada.numero,
      );
      await guardarEntrenadorUsuario(db, nuevo);
      return nuevo;
    });
/// Una revision cada ocho partidos como maximo; se guarda para que recargar
/// la partida no cambie la decision ni repita una advertencia.
Future<AvisoLaboral> revisarSituacionLaboral(AppDatabase db) =>
    db.transaction(() async {
      final estado = await leerEntrenadorUsuario(db);
      if (estado == null || estado.equipo == null) return AvisoLaboral.ninguno;
      final temporada = await leerTemporada(db);
      final record = await recordDeEstaTemporada(db, estado.equipo!);
      final jugados = record.victorias + record.derrotas;
      final misma = temporada.numero == estado.temporadaRevisionLaboral;
      final anterior = misma ? estado.partidosUltimaRevision : 0;
      if (jugados < 24 || jugados - anterior < 8 || jugados >= 82) {
        return AvisoLaboral.ninguno;
      }
      final revision = revisarRendimientoTecnico(
        confianza: estado.confianza,
        jugados: jugados,
        victorias: record.victorias,
        objetivo: estado.temporadaLimiteObjetivo > temporada.numero
            ? (estado.objetivoVictorias - 10).clamp(0, 82)
            : estado.objetivoVictorias,
        avisoEn: misma ? estado.partidoAvisoDirectiva : 0,
        azar: Random(estado.entrenadorId * 100000 + temporada.numero * 100 +
            jugados).nextDouble(),
      );
      final despedido = revision.aviso == AvisoLaboral.despedido;
      if (despedido) await despedirEntrenador(db, estado.equipo!);
      await guardarEntrenadorUsuario(db, estado.copyWith(
        confianza: revision.confianza,
        sinEquipo: despedido,
        temporadaRevisionLaboral: temporada.numero,
        partidosUltimaRevision: jugados,
        partidoAvisoDirectiva: revision.avisoEn,
        bonusObjetivo: despedido ? 0 : estado.bonusObjetivo,
      ));
      if (despedido) await cubrirBanquillosTrasOferta(db);
      return revision.aviso;
    });
