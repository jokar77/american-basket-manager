import 'package:drift/drift.dart';

/// Recuerda, mientras dura una transacción, lo que ya se ha leído, para no
/// volver a preguntárselo a la base.
///
/// En el navegador la base vive en otro hilo y cada consulta es un viaje de
/// ida y vuelta con las filas a cuestas. Cerrar el verano hacía unas cinco
/// mil, casi todas la misma pregunta repetida ("la plantilla de este
/// equipo"), y en un móvil eso eran muchos segundos con la ruedecita.
///
/// Solo dentro de una transacción, y no es por prudencia de más: ahí nadie
/// más puede escribir (ni otra pestaña con la misma partida abierta), así
/// que lo recordado no puede quedarse viejo. En cuanto se escribe en una
/// tabla se olvida todo lo leído de ella.
class MemoriaDeLecturas extends QueryInterceptor {
  final _porTransaccion =
      <QueryExecutor, Map<_Consulta, List<Map<String, Object?>>>>{};

  /// Cambia con cada escritura: una lectura que se cruza con una no se
  /// guarda, que podría traer lo de antes.
  int _escrituras = 0;

  static final _tablaEscrita = RegExp(
      r'^\s*(?:INSERT\s+(?:OR\s+\w+\s+)?INTO|REPLACE\s+INTO|'
      r'UPDATE(?:\s+OR\s+\w+)?|DELETE\s+FROM)\s+"?(\w+)"?',
      caseSensitive: false);

  void _olvidar(String sentencia) {
    _escrituras++;
    final tabla = _tablaEscrita.firstMatch(sentencia)?.group(1);
    for (final recordado in _porTransaccion.values) {
      if (tabla == null) {
        recordado.clear();
      } else {
        // Basta con que la nombre: de más se olvida sin peligro.
        recordado.removeWhere((c, _) => c.sentencia.contains(tabla));
      }
    }
  }

  void _olvidarTodo() {
    _escrituras++;
    for (final recordado in _porTransaccion.values) {
      recordado.clear();
    }
  }

  @override
  TransactionExecutor beginTransaction(QueryExecutor parent) {
    final transaccion = super.beginTransaction(parent);
    // Una transacción dentro de otra ve lo mismo que la de fuera, así que
    // comparten memoria.
    _porTransaccion[transaccion] = _porTransaccion[parent] ?? {};
    return transaccion;
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) {
    _porTransaccion.remove(inner);
    return super.commitTransaction(inner);
  }

  @override
  Future<void> rollbackTransaction(TransactionExecutor inner) async {
    _porTransaccion.remove(inner);
    // Deshacer una transacción de dentro devuelve las tablas a como estaban.
    try {
      await super.rollbackTransaction(inner);
    } finally {
      _olvidarTodo();
    }
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
      QueryExecutor executor, String statement, List<Object?> args) async {
    final recordado = _porTransaccion[executor];
    if (recordado == null) return super.runSelect(executor, statement, args);

    final consulta = _Consulta(statement, args);
    final guardada = recordado[consulta];
    if (guardada != null) return guardada;

    final escriturasAntes = _escrituras;
    final filas = await super.runSelect(executor, statement, args);
    if (escriturasAntes == _escrituras) recordado[consulta] = filas;
    return filas;
  }

  /// Se olvida antes y después: una lectura que llegue mientras se escribe
  /// tampoco puede quedarse con lo de antes.
  Future<T> _escribiendo<T>(
      String sentencia, Future<T> Function() escribir) async {
    _olvidar(sentencia);
    try {
      return await escribir();
    } finally {
      _olvidar(sentencia);
    }
  }

  @override
  Future<int> runInsert(
          QueryExecutor executor, String statement, List<Object?> args) =>
      _escribiendo(
          statement, () => super.runInsert(executor, statement, args));

  @override
  Future<int> runUpdate(
          QueryExecutor executor, String statement, List<Object?> args) =>
      _escribiendo(
          statement, () => super.runUpdate(executor, statement, args));

  @override
  Future<int> runDelete(
          QueryExecutor executor, String statement, List<Object?> args) =>
      _escribiendo(
          statement, () => super.runDelete(executor, statement, args));

  @override
  Future<void> runCustom(
      QueryExecutor executor, String statement, List<Object?> args) async {
    _olvidarTodo();
    try {
      await super.runCustom(executor, statement, args);
    } finally {
      _olvidarTodo();
    }
  }

  @override
  Future<void> runBatched(
      QueryExecutor executor, BatchedStatements statements) async {
    statements.statements.forEach(_olvidar);
    try {
      await super.runBatched(executor, statements);
    } finally {
      statements.statements.forEach(_olvidar);
    }
  }
}

class _Consulta {
  final String sentencia;
  final List<Object?> argumentos;

  _Consulta(this.sentencia, this.argumentos);

  @override
  bool operator ==(Object other) {
    if (other is! _Consulta ||
        other.sentencia != sentencia ||
        other.argumentos.length != argumentos.length) {
      return false;
    }
    for (var i = 0; i < argumentos.length; i++) {
      if (argumentos[i] != other.argumentos[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(sentencia, Object.hashAll(argumentos));
}
