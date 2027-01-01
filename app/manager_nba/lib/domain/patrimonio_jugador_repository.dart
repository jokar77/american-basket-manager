import '../data/database/app_database.dart';
import 'progreso_global_jugador.dart';
import 'progreso_global_jugador_repository.dart';

/// Activos permanentes del perfil. Identificadores estables en SQLite.
/// No mejoran potencial, resultados ni probabilidad de éxito deportivo.
enum ActivoLegadoJugador {
  academia(3000000000),
  centro(5000000000),
  // Conservado para interpretar compras de versiones de desarrollo.
  museo(8000000000),
  ciudad(15000000000);

  const ActivoLegadoJugador(this.precio);
  final int precio;
}

class PatrimonioJugador {
  PatrimonioJugador({
    required this.gananciasHistoricas,
    required this.gananciasLiquidadas,
    required Map<String, int> compras,
  }) : compras = Map.unmodifiable(compras);

  /// Incluye las carreras activas; nunca se reduce al gastar.
  final int gananciasHistoricas;
  /// Dinero neto de carreras retiradas (salarios menos servicios usados).
  final int gananciasLiquidadas;
  final Map<String, int> compras;

  int get gastado => compras.values.fold(0, (a, b) => a + b);
  int get disponible =>
      gananciasLiquidadas > gastado ? gananciasLiquidadas - gastado : 0;
  bool posee(ActivoLegadoJugador activo) => compras.containsKey(activo.name);
  bool get galeriaCompleta => compras.containsKey(claveGaleriaCompletaJugador);

  /// La compra antigua de museo completo equivale a las ocho salas básicas.
  int nivelSala(SalaMuseoJugador sala) {
    var nivel = posee(ActivoLegadoJugador.museo) ? 1 : 0;
    while (nivel < SalaMuseoJugador.precios.length &&
        compras.containsKey(sala.clave(nivel + 1))) {
      nivel++;
    }
    return nivel;
  }

  int get salasAbiertas => SalaMuseoJugador.values.where((s) => nivelSala(s) > 0).length;
  int get nivelesMuseo => SalaMuseoJugador.values.fold(0, (n, s) => n + nivelSala(s));
}

enum ResultadoCompraLegado { comprado, yaComprado, fondosInsuficientes }

/// El museo es modular: tres niveles por sala, con coste de ampliación.
enum SalaMuseoJugador {
  campeones, premios, fama, records, camisetas, internacional, temporadas, inmortalidad;

  // La sala inicial es la inversión principal; ampliar su exposición cuesta
  // menos que inaugurarla, pero sigue exigiendo varias carreras.
  static const precios = [1000000000, 500000000, 750000000];
  String clave(int nivel) => 'museo_${name}_$nivel';
}


Future<PatrimonioJugador> leerPatrimonioJugador(AppDatabase db) =>
    db.transaction(() async {
      final registro = await leerRegistroJugadores(db);
      final filas = await db.customSelect(
        'SELECT clave, coste FROM patrimonio_jugador',
      ).get();
      return PatrimonioJugador(
        gananciasHistoricas: registro.total(MetricaLogroJugador.ganancias),
        gananciasLiquidadas: registro.leyendas.fold<int>(
          0, (total, r) => total + r.patrimonioNeto,
        ),
        compras: {
          for (final fila in filas)
            fila.read<String>('clave'): fila.read<int>('coste'),
        },
      );
    });

/// La comprobación y escritura van juntas. Abrir la pantalla, tocar dos
/// veces o cambiar de ranura no puede duplicar compras ni generar dinero.
Future<ResultadoCompraLegado> comprarActivoLegadoJugador(
  AppDatabase db,
  ActivoLegadoJugador activo,
) =>
    db.transaction(() async {
      final patrimonio = await leerPatrimonioJugador(db);
      // El museo monolítico ya no se vende: se amplían las salas.
      if (activo == ActivoLegadoJugador.museo || patrimonio.posee(activo)) {
        return ResultadoCompraLegado.yaComprado;
      }
      if (patrimonio.disponible < activo.precio) {
        return ResultadoCompraLegado.fondosInsuficientes;
      }
      await db.customStatement(
        'INSERT INTO patrimonio_jugador (clave, coste) VALUES (?, ?)',
        [activo.name, activo.precio],
      );
      return ResultadoCompraLegado.comprado;
    });


const claveGaleriaCompletaJugador = 'galeria_completa';
const precioGaleriaCompletaJugador = 1000000000;

Future<ResultadoCompraLegado> comprarGaleriaCompletaJugador(AppDatabase db) =>
    db.transaction(() async {
      final patrimonio = await leerPatrimonioJugador(db);
      if (patrimonio.galeriaCompleta) return ResultadoCompraLegado.yaComprado;
      if (patrimonio.disponible < precioGaleriaCompletaJugador) {
        return ResultadoCompraLegado.fondosInsuficientes;
      }
      await db.customStatement(
        'INSERT INTO patrimonio_jugador (clave, coste) VALUES (?, ?)',
        [claveGaleriaCompletaJugador, precioGaleriaCompletaJugador],
      );
      return ResultadoCompraLegado.comprado;
    });

/// Compra solo el próximo nivel. Dos pulsaciones no compran dos niveles:
/// el nivel esperado se envía desde la interfaz, no se recalcula al cobrar.
Future<ResultadoCompraLegado> ampliarSalaMuseoJugador(
  AppDatabase db,
  SalaMuseoJugador sala,
  int nivel,
) =>
    db.transaction(() async {
      final patrimonio = await leerPatrimonioJugador(db);
      if (nivel < 1 || nivel > SalaMuseoJugador.precios.length ||
          nivel != patrimonio.nivelSala(sala) + 1) {
        return ResultadoCompraLegado.yaComprado;
      }
      final precio = SalaMuseoJugador.precios[nivel - 1];
      if (patrimonio.disponible < precio) {
        return ResultadoCompraLegado.fondosInsuficientes;
      }
      await db.customStatement(
        'INSERT INTO patrimonio_jugador (clave, coste) VALUES (?, ?)',
        [sala.clave(nivel), precio],
      );
      return ResultadoCompraLegado.comprado;
    });
