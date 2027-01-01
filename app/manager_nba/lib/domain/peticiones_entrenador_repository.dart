import 'dart:math';

import 'package:drift/drift.dart';

import '../data/database/app_database.dart';
import 'agencia_libre_repository.dart';
import 'bandeja_entrenador.dart';
import 'calendario_repository.dart';
import 'contratos_repository.dart';
import 'draft_repository.dart' show plantillaMaxima;
import 'entrenador_usuario_repository.dart';
import 'equipos_especiales.dart';
import 'habilidades_entrenador.dart';
import 'nueva_temporada_repository.dart';
import 'partida_entrenador.dart';
import 'peticiones_entrenador.dart';
import 'posiciones.dart';
import 'salarios.dart';
import 'tipo_evento_temporada.dart';
import 'traspasos_repository.dart';

Set<int> jugadoresImprescindibles(
  EstadoEntrenadorUsuario? estado, String equipo, int temporada,
) => {
  for (final p in estado?.peticiones ?? const <PeticionTecnica>[])
    if (p.tipo == TipoPeticionTecnica.imprescindible && p.equipo == equipo &&
        p.temporada == temporada && p.estado == EstadoPeticionTecnica.aceptada &&
        p.jugadorId != null) p.jugadorId!,
};

/// Las solicitudes no son órdenes: la dirección decide antes de negociar
/// y respeta las mismas restricciones salariales y deportivas de la liga.
Future<PeticionTecnica> solicitarAlDirector(
  AppDatabase db, TipoPeticionTecnica tipo, {int? jugadorId, String? puesto,
}) => db.transaction(() async {
  final estado = await leerEntrenadorUsuario(db);
  if (estado == null || estado.equipo == null) {
    throw StateError('No hay equipo dirigido');
  }
  final equipo = estado.equipo!;
  final temporada = await leerTemporada(db);
  final fecha = await fechaActualDeLaLiga(db) ?? DateTime(temporada.anioInicio, 10, 1);
  final jugador = jugadorId == null ? null : await (db.select(db.jugadores)
    ..where((j) => j.id.equals(jugadorId) & j.retirado.equals(false))).getSingleOrNull();
  final porPuesto = tipo == TipoPeticionTecnica.refuerzoPorPuesto ||
      tipo == TipoPeticionTecnica.draft;
  if (porPuesto ? puesto == null || !posicionesEquipo.contains(puesto) : jugador == null) {
    throw ArgumentError('Falta el objetivo de la solicitud');
  }
  final clave = '${temporada.numero}:$equipo:${tipo.name}:${porPuesto ? puesto : jugadorId}';
  final anterior = estado.peticiones.where((p) => p.id == clave).firstOrNull;
  if (anterior != null) return anterior;
  final peticion = PeticionTecnica(id: clave, tipo: tipo, equipo: equipo,
    temporada: temporada.numero, fecha: fecha, objetivo: jugador?.nombreFicticio ?? puesto!,
    jugadorId: jugadorId);

  final plantilla = await plantillaParaTraspasos(db, equipo);
  final protegidos = jugadoresImprescindibles(estado, equipo, temporada.numero);
  final rng = Random(temporada.numero * 1000003 + estado.entrenadorId * 31 +
      (jugadorId ?? posicionesEquipo.indexOf(puesto!)) * 101 + tipo.index * 1009);
  bool escucha(double necesidad, double coste) => rng.nextDouble() < probabilidadDeEscucharTecnico(
    labia: estado.habilidades.nivel(HabilidadEntrenador.labia),
    confianza: estado.confianza, prestigio: estado.prestigio,
    necesidad: necesidad, coste: coste,
  );
  double necesidadDe(Jugador j) {
    final competidores = plantilla.where((a) => juegaComodoDe(a, j.posicion)).toList();
    if (competidores.length < 2) return 1;
    return ((j.media - competidores[1].media + 5) / 20).clamp(0, 1);
  }
  Future<PeticionTecnica> comprar(Jugador j) async {
    if (j.equipo == equipoAgenciaLibre) {
      if (await haPasadoFechaLimite(db, equipo, TipoEventoTemporada.finAgenciaLibre)) {
        return peticion.resolver(MotivoPeticionTecnica.mercadoCerrado);
      }
      if (plantilla.length >= plantillaMaxima) {
        return peticion.resolver(MotivoPeticionTecnica.plantillaCompleta);
      }
      final salario = precioDeAgenteLibre(j);
      if (!await puedeAsumir(db, equipo, salario)) {
        return peticion.resolver(MotivoPeticionTecnica.sinPresupuesto);
      }
      if (!escucha(necesidadDe(j), salario / salarioMaximo)) {
        return peticion.resolver(MotivoPeticionTecnica.noEsPrioridad);
      }
      final respuesta = await ofrecerContratoFichaje(db, j.id, equipo: equipo,
        salario: salario, anios: aniosContratoEstimados(edad: j.edad), random: rng);
      return peticion.resolver(respuesta.aceptada
        ? MotivoPeticionTecnica.realizada : MotivoPeticionTecnica.noHayAcuerdo,
        detalle: respuesta.aceptada ? j.nombreFicticio : '');
    }
    if (!esFranquicia(j.equipo) || j.equipo == equipo) {
      return peticion.resolver(MotivoPeticionTecnica.jugadorNoDisponible);
    }
    if (await haPasadoFechaLimite(db, equipo, TipoEventoTemporada.fechaLimiteTraspasos)) {
      return peticion.resolver(MotivoPeticionTecnica.mercadoCerrado);
    }
    final propuestas = await buscarFichajeDe(db, equipoUsuario: equipo, jugadorObjetivoId: j.id);
    double coste(PropuestaTraspaso p) => costeDeTraspasoTecnico(
      valorEntregado: p.valorQueEntregas, valorRecibido: p.valorQueRecibes,
      edadObjetivo: j.edad, objetivoVictorias: estado.objetivoVictorias,
      primerasRondas: p.picksQueSalen.where((x) => x.ronda == 1).length,
      jovenesConRecorrido: p.jugadoresQueSalen.where((x) =>
          x.edad <= 25 && x.potencial - x.media >= 4).length,
    );
    final candidatas = propuestas.where((p) =>
        !p.idsQueSalen.any(protegidos.contains) &&
        p.valorQueEntregas <= p.valorQueRecibes * 1.35 &&
        p.picksQueSalen.length <= 1).toList()
      ..sort((a, b) => coste(a).compareTo(coste(b)));
    final propuesta = candidatas.firstOrNull;
    if (propuesta == null) {
      return peticion.resolver(MotivoPeticionTecnica.noHayAcuerdo);
    }
    if (!escucha(necesidadDe(j), coste(propuesta))) {
      return peticion.resolver(MotivoPeticionTecnica.noEsPrioridad,
          detalle: '${propuesta.resumenQueSale} → ${propuesta.resumenQueLlega}');
    }
    return _cerrarPropuesta(db, peticion, propuesta);
  }

  PeticionTecnica resultado;
  switch (tipo) {
    case TipoPeticionTecnica.fichar:
      resultado = await comprar(jugador!);
    case TipoPeticionTecnica.refuerzoPorPuesto:
      final libres = (await agentesLibres(db)).where((j) => juegaComodoDe(j, puesto!)).toList();
      Jugador? candidato;
      if (plantilla.length < plantillaMaxima && !await haPasadoFechaLimite(db, equipo, TipoEventoTemporada.finAgenciaLibre)) {
        for (final j in libres.where((j) => necesidadDe(j) >= 0.3)) {
          if (await puedeAsumir(db, equipo, precioDeAgenteLibre(j))) {
            candidato = j;
            break;
          }
        }
      }
      if (candidato == null && !await haPasadoFechaLimite(db, equipo, TipoEventoTemporada.fechaLimiteTraspasos)) {
        final candidatos = (await db.select(db.jugadores).get()).where((j) =>
          esFranquicia(j.equipo) && j.equipo != equipo && !j.retirado &&
          juegaComodoDe(j, puesto!) && j.media <= 85 && necesidadDe(j) >= 0.5).toList()
          ..sort((a, b) => b.media.compareTo(a.media));
        candidato = candidatos.firstOrNull;
      }
      if (candidato == null) {
        resultado = peticion.resolver(MotivoPeticionTecnica.noHayAcuerdo);
      } else {
        resultado = await comprar(candidato);
      }
    case TipoPeticionTecnica.salida:
      final objetivoSalida = jugador!;
      if (objetivoSalida.equipo != equipo) {
        resultado = peticion.resolver(MotivoPeticionTecnica.jugadorNoDisponible);
      } else if (protegidos.contains(objetivoSalida.id)) {
        resultado = peticion.resolver(MotivoPeticionTecnica.protegePlantilla);
      } else if (await haPasadoFechaLimite(db, equipo, TipoEventoTemporada.fechaLimiteTraspasos)) {
        resultado = peticion.resolver(MotivoPeticionTecnica.mercadoCerrado);
      } else if (!escucha(estado.bandeja.relacionDe(objetivoSalida.id).satisfaccion < 40 ? 0.9 : 0.4,
          plantilla.indexWhere((j) => j.id == objetivoSalida.id) < 3 ? 0.9 : 0.2)) {
        resultado = peticion.resolver(MotivoPeticionTecnica.noEsPrioridad);
      } else {
        final propuestas = await buscarSalidaPara(db, equipoUsuario: equipo, jugadorIds: [objetivoSalida.id]);
        final propuesta = propuestas.where((p) => p.valorQueRecibes >= p.valorQueEntregas * 0.8).firstOrNull;
        resultado = propuesta == null ? peticion.resolver(MotivoPeticionTecnica.noHayAcuerdo)
            : await _cerrarPropuesta(db, peticion, propuesta);
      }
    case TipoPeticionTecnica.renovar:
      final objetivoRenovar = jugador!;
      if (objetivoRenovar.equipo != equipo || objetivoRenovar.aniosContrato > 1) {
        resultado = peticion.resolver(MotivoPeticionTecnica.jugadorNoDisponible);
      } else {
        final salario = valorDeMercado(objetivoRenovar);
        if (!await puedeAsumir(db, equipo, salario, salarioQueLibera: objetivoRenovar.salario)) {
          resultado = peticion.resolver(MotivoPeticionTecnica.sinPresupuesto);
        } else if (!escucha(necesidadDe(objetivoRenovar), salario / salarioMaximo)) {
          resultado = peticion.resolver(MotivoPeticionTecnica.noEsPrioridad);
        } else {
          final respuesta = await ofrecerRenovacion(db, objetivoRenovar.id, salario: salario,
            anios: aniosContratoEstimados(edad: objetivoRenovar.edad), random: rng);
          resultado = peticion.resolver(respuesta.aceptada
              ? MotivoPeticionTecnica.realizada : MotivoPeticionTecnica.noHayAcuerdo);
        }
      }
    case TipoPeticionTecnica.imprescindible:
      if (jugador!.equipo != equipo) {
        resultado = peticion.resolver(MotivoPeticionTecnica.jugadorNoDisponible);
      } else if (protegidos.length >= 3 || !escucha(0.8, 0.15)) {
        resultado = peticion.resolver(MotivoPeticionTecnica.noEsPrioridad);
      } else {
        resultado = peticion.resolver(MotivoPeticionTecnica.prioridadAceptada);
      }
    case TipoPeticionTecnica.draft:
      resultado = peticion.resolver(escucha(0.8, 0.1)
          ? MotivoPeticionTecnica.prioridadAceptada : MotivoPeticionTecnica.noEsPrioridad);
  }
  final actual = (await leerEntrenadorUsuario(db))!;
  final mensaje = MensajeTecnico(id: "peticion:${resultado.id}",
    tipo: resultado.estado == EstadoPeticionTecnica.aceptada
        ? TipoMensajeTecnico.peticionAceptada : TipoMensajeTecnico.peticionRechazada,
    equipo: equipo, temporada: temporada.numero, fecha: fecha, nombres: [resultado.objetivo]);
  await guardarEntrenadorUsuario(db, actual.copyWith(peticiones: [resultado, ...actual.peticiones],
    bandeja: actual.bandeja.recibir(mensaje)));
  return resultado;
});

Future<PeticionTecnica> _cerrarPropuesta(
    AppDatabase db, PeticionTecnica peticion, PropuestaTraspaso p) async {
  final hecho = await ejecutarTraspaso(db, equipoUsuario: peticion.equipo,
      equipoRival: p.equipoRival, tuyos: p.idsQueSalen, suyos: p.idsQueLlegan,
      tusPicks: p.idsPicksQueSalen, susPicks: p.idsPicksQueLlegan);
  return peticion.resolver(hecho ? MotivoPeticionTecnica.realizada
      : MotivoPeticionTecnica.mercadoCerrado,
      detalle: hecho ? '${p.resumenQueSale} → ${p.resumenQueLlega}' : '');
}
