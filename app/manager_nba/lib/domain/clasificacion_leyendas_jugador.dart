import 'progreso_global_jugador.dart';

/// No hay una nota artificial de quién es mejor. Cada clasificación y
/// comparación usa una magnitud concreta y conocida por quien juega.
enum MetricaLeyendaJugador {
  puntos, asistencias, rebotes, anillos, mvp, allStar, mejorMedia,
  temporadas, partidos, ganancias, patrimonioNeto, puntosPorPartido,
  asistenciasPorPartido, rebotesPorPartido, hallDeLaFama;

  num? valor(ResumenJugadorGlobal r) => switch (this) {
    puntos => r.puntos,
    asistencias => r.asistencias,
    rebotes => r.rebotes,
    anillos => r.anillos,
    mvp => r.mvp,
    allStar => r.allStar,
    mejorMedia => r.mejorMedia,
    temporadas => r.temporadas,
    partidos => r.partidos,
    ganancias => r.ganancias,
    patrimonioNeto => r.patrimonioNeto,
    puntosPorPartido => r.partidos == 0 ? null : (r.puntos * 10 / r.partidos).round() / 10,
    asistenciasPorPartido => r.partidos == 0 ? null : (r.asistencias * 10 / r.partidos).round() / 10,
    rebotesPorPartido => r.partidos == 0 ? null : (r.rebotes * 10 / r.partidos).round() / 10,
    hallDeLaFama => r.hallDeLaFama ? 1 : 0,
  };

  bool get esMedia => this == puntosPorPartido || this == asistenciasPorPartido || this == rebotesPorPartido;
  bool get esDinero => this == ganancias || this == patrimonioNeto;
}

typedef FilaClasificacionLeyenda = ({ResumenJugadorGlobal jugador, int? puesto, num? valor});

List<FilaClasificacionLeyenda> clasificarLeyendasJugador(
  Iterable<ResumenJugadorGlobal> registros, MetricaLeyendaJugador metrica,
) {
  final lista = [
    for (final r in registros)
      if (r.retirado) (jugador: r, valor: metrica.valor(r)),
  ]..sort((a,b) {
    final x = a.valor;
    final y = b.valor;
    if (x == null || y == null) {
      if (x == null && y != null) return 1;
      if (x != null && y == null) return -1;
    } else {
      final comparacion = y.compareTo(x);
      if (comparacion != 0) return comparacion;
    }
    return a.jugador.id.compareTo(b.jugador.id);
  });
  final resultado = <FilaClasificacionLeyenda>[];
  num? previo;
  int? puesto;
  for (var i = 0; i < lista.length; i++) {
    final f = lista[i];
    if (f.valor == null) {
      puesto = null;
    } else if (previo == null || f.valor != previo) {
      puesto = i + 1;
    }
    resultado.add((jugador: f.jugador, puesto: puesto, valor: f.valor));
    previo = f.valor;
  }
  return resultado;
}

enum VentajaLeyenda { izquierda, derecha, empate, sinDatos }

VentajaLeyenda compararMetricaLeyenda(
  ResumenJugadorGlobal a, ResumenJugadorGlobal b, MetricaLeyendaJugador metrica,
) {
  final x = metrica.valor(a);
  final y = metrica.valor(b);
  if (x == null || y == null) return VentajaLeyenda.sinDatos;
  if (x > y) return VentajaLeyenda.izquierda;
  if (y > x) return VentajaLeyenda.derecha;
  return VentajaLeyenda.empate;
}
