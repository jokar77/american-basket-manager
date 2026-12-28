/// Lo que inclina un partido.
enum FactorDePartido {
  plantilla,
  bajas,
  puestos,
  cansancio,
  entrenador,
  estilo,
  campo,

  /// Lo que ha metido el equipo de más (o de menos) sobre lo esperado.
  aciertoPropio,

  /// Lo mismo del rival, visto desde el equipo: si él acierta, resta.
  aciertoRival,
  prorroga;

  /// Si está en tu mano cambiarlo: los demás son del día.
  bool get seTrabaja => index <= estilo.index;
}

/// En cuántos puntos ha inclinado cada cosa un partido, vista desde un
/// equipo: positivo a favor, negativo en contra. **Suman la diferencia
/// exacta del marcador**, porque salen de las mismas cuentas con las que se
/// ha jugado (ver `simularPartido`): no es una explicación a posteriori.
class PorQue {
  final Map<FactorDePartido, double> puntos;

  const PorQue(this.puntos);

  double operator [](FactorDePartido factor) => puntos[factor] ?? 0;

  /// El mismo partido, visto por el otro equipo.
  PorQue get delOtroLado => PorQue({
        for (final MapEntry(key: factor, value: valor) in puntos.entries)
          switch (factor) {
            FactorDePartido.aciertoPropio => FactorDePartido.aciertoRival,
            FactorDePartido.aciertoRival => FactorDePartido.aciertoPropio,
            _ => factor,
          }: -valor,
      });

  /// La media de varios partidos, todos vistos desde el mismo equipo. En
  /// cuantos más, menos pesa la suerte y más se ve lo que se repite.
  factory PorQue.media(List<PorQue> partidos) => PorQue({
        if (partidos.isNotEmpty)
          for (final f in FactorDePartido.values)
            f: partidos.fold(0.0, (suma, p) => suma + p[f]) / partidos.length,
      });

  Map<String, double> aJson() =>
      {for (final e in puntos.entries) e.key.name: e.value};

  static PorQue? desdeJson(Map<String, dynamic>? json) => json == null
      ? null
      : PorQue({
          for (final f in FactorDePartido.values)
            if (json[f.name] case final num v) f: v.toDouble(),
        });
}
