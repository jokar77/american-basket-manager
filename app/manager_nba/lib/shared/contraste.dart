import 'package:material_ui/material_ui.dart';

/// Color de texto que se lee bien encima de [fondo].
///
/// Cualquier sitio que pinte un fondo de color fijo (el amarillo de
/// campeón, el color de un equipo...) tiene que usar esto en vez de dejar
/// que el texto herede el color del tema: en modo oscuro el texto por
/// defecto es claro, y encima de un fondo claro fijo se volvía ilegible.
Color textoSobre(Color fondo) =>
    ThemeData.estimateBrightnessForColor(fondo) == Brightness.dark
        ? Colors.white
        : Colors.black87;

/// Contraste entre dos colores, de 1 (iguales) a 21 (negro sobre blanco).
double contrasteEntre(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final claro = la > lb ? la : lb;
  final oscuro = la > lb ? lb : la;
  return (claro + 0.05) / (oscuro + 0.05);
}

/// Versión atenuada de [textoSobre], para subtítulos y texto secundario
/// encima de un fondo de color.
Color textoSecundarioSobre(Color fondo) =>
    textoSobre(fondo).withValues(alpha: 0.75);

/// Ajusta [color] para que se lea como *texto* sobre el fondo del tema
/// actual, conservando el tono.
///
/// Los colores de equipo son identidad, no legibilidad: hay azules marinos
/// que desaparecen en modo oscuro y amarillos que desaparecen en claro. Se
/// aclara u oscurece lo justo para llegar a 4,5:1, el mínimo recomendado
/// para texto normal. Vale tanto sobre el fondo de la app como sobre
/// un panel.
Color colorLegibleComoTexto(Color color, BuildContext context) {
  final hsl = HSLColor.fromColor(color);
  final esOscuro = Theme.of(context).brightness == Brightness.dark;
  var luminosidad = esOscuro
      ? (hsl.lightness < 0.62 ? 0.62 : hsl.lightness)
      : (hsl.lightness > 0.42 ? 0.42 : hsl.lightness);
  final tema = Theme.of(context);
  final fondos = [
    tema.scaffoldBackgroundColor,
    tema.cardTheme.color ?? tema.colorScheme.surface,
  ];
  var ajustado = hsl.withLightness(luminosidad).toColor();
  // La luminosidad HSL no es la que ve el ojo: un amarillo al 42% sigue
  // siendo claro. Se sigue moviendo hasta que contrasta de verdad.
  while (fondos.any((f) => contrasteEntre(ajustado, f) < 4.5) &&
      luminosidad > 0 &&
      luminosidad < 1) {
    luminosidad = (luminosidad + (esOscuro ? 0.02 : -0.02)).clamp(0.0, 1.0);
    ajustado = hsl.withLightness(luminosidad).toColor();
  }
  return ajustado;
}

/// El color con el que se rotula ENCIMA del color principal de un equipo.
///
/// Lo natural es su segundo color (el oro de Denver sobre su azul marino),
/// pero hay clubes cuyos dos colores se parecen demasiado o que llevan negro
/// sobre azul marino. Cuando el contraste entre los dos no da, se cae al
/// blanco o al negro que toque.
Color acentoDeEquipo(Color primario, Color secundario) =>
    contrasteEntre(primario, secundario) >= 2.2
        ? secundario
        : textoSobre(primario);
