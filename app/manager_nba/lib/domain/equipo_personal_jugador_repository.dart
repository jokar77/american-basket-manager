import 'package:drift/drift.dart' show Variable;

import '../data/database/app_database.dart';
import 'seleccion_nacional.dart';

/// Solo un especialista por temporada. Los costes son por servicio, no
/// permanentes. Elegir uno nunca aumenta el techo de talento del personaje.
enum EspecialistaJugador {
  fisioterapia(3000000),
  preparacion(5000000),
  representacion(2000000);

  const EspecialistaJugador(this.coste);
  final int coste;

  double get factorFragilidad => this == fisioterapia ? 0.85 : 1.0;
  int get efectoMedia => this == preparacion ? 1 : 0;
  int mejorarOferta(int valor) => this == representacion
      ? (valor * 105 ~/ 100 ~/ 100000 * 100000) : valor;
}

class FinanzasCarreraJugador {
  const FinanzasCarreraJugador({
    required this.ingresos, required this.gastado, required this.temporadaSiguiente,
    required this.puedeContratar, this.reserva, this.costeReserva = 0,
    this.primasSeleccion = 0,
  });

  final int ingresos, gastado, temporadaSiguiente, costeReserva, primasSeleccion;
  final bool puedeContratar;
  final EspecialistaJugador? reserva;

  int get patrimonioNeto => ingresos > gastado ? ingresos - gastado : 0;
  int get disponible => patrimonioNeto > costeReserva
      ? patrimonioNeto - costeReserva : 0;
}

enum ResultadoReservaPersonal { reservado, ocupado, sinFondos, noDisponible }

/// El gasto se devenga únicamente al cerrar la temporada que usa el
/// servicio. Si te retiras antes, aquella reserva no se liquida.
Future<FinanzasCarreraJugador> leerFinanzasCarreraJugador(AppDatabase db) =>
    db.transaction(() async {
      final estado = await (db.select(db.partidaCarrera)
          ..where((t) => t.id.equals(0))).getSingleOrNull();
      final cerradas = estado?.temporadaNba ?? 0;
      final activa = estado?.fase == 'nba';
      final salarios = (await db.select(db.historialTemporadaCarrera).get())
          .fold<int>(0, (n, t) => n + t.salario);
      final primas = (await db.select(db.historialSeleccion).get()).fold<int>(0,
          (n, t) => n + primaSeleccionJugador(
            TorneoSeleccion.values.byName(t.torneo),
            PuestoSeleccion.values.byName(t.puesto),
          ));
      final filas = await db.customSelect(
        'SELECT temporada, especialista, coste FROM equipo_personal_jugador',
      ).get();
      var gastado = 0;
      var costeReserva = 0;
      EspecialistaJugador? reserva;
      for (final fila in filas) {
        final temporada = fila.read<int>('temporada');
        if (temporada <= cerradas) {
          gastado += fila.read<int>('coste');
        } else if (activa && temporada == cerradas + 1) {
          reserva = EspecialistaJugador.values.byName(fila.read<String>('especialista'));
          costeReserva = fila.read<int>('coste');
        }
      }
      return FinanzasCarreraJugador(
        ingresos: salarios + primas, primasSeleccion: primas,
        gastado: gastado, temporadaSiguiente: cerradas + 1,
        puedeContratar: activa, reserva: reserva, costeReserva: costeReserva,
      );
    });

Future<int> gastoPersonalCerradoJugador(AppDatabase db, int temporadas) async {
  final fila = await db.customSelect(
    'SELECT COALESCE(SUM(coste), 0) AS total FROM equipo_personal_jugador '
    'WHERE temporada <= ?',
    variables: [Variable<int>(temporadas)],
  ).getSingle();
  return fila.read<int>('total');
}

Future<EspecialistaJugador?> especialistaDeTemporada(
  AppDatabase db, int temporada,
) async {
  final fila = await db.customSelect(
    'SELECT especialista FROM equipo_personal_jugador WHERE temporada = ?',
    variables: [Variable<int>(temporada)],
  ).getSingleOrNull();
  return fila == null ? null
      : EspecialistaJugador.values.byName(fila.read<String>('especialista'));
}

/// La temporada esperada se captura en la pantalla; una acción vieja no
/// puede reservar ni cancelar el servicio de una temporada distinta.
Future<ResultadoReservaPersonal> reservarEspecialistaJugador(
  AppDatabase db, int temporada, EspecialistaJugador especialista,
) =>
    db.transaction(() async {
      final f = await leerFinanzasCarreraJugador(db);
      if (!f.puedeContratar || f.temporadaSiguiente != temporada) {
        return ResultadoReservaPersonal.noDisponible;
      }
      if (f.reserva != null) return ResultadoReservaPersonal.ocupado;
      if (f.disponible < especialista.coste) return ResultadoReservaPersonal.sinFondos;
      await db.customStatement(
        'INSERT INTO equipo_personal_jugador (temporada, especialista, coste) VALUES (?, ?, ?)',
        [temporada, especialista.name, especialista.coste],
      );
      return ResultadoReservaPersonal.reservado;
    });

Future<bool> cancelarEspecialistaJugador(AppDatabase db, int temporada) =>
    db.transaction(() async {
      final f = await leerFinanzasCarreraJugador(db);
      if (!f.puedeContratar || f.temporadaSiguiente != temporada || f.reserva == null) {
        return false;
      }
      await db.customStatement(
        'DELETE FROM equipo_personal_jugador WHERE temporada = ?', [temporada],
      );
      return true;
    });
