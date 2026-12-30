import 'habilidades_entrenador.dart';

/// Una oferta se conserva tal cual al cerrar la app; la directiva no cambia
/// de idea cada vez que se abre la pantalla de contratos.
class OfertaLaboralEntrenador {
  final String equipo;
  final int salario;
  final int anios;
  final int objetivo;
  final bool continuidad;

  const OfertaLaboralEntrenador({
    required this.equipo,
    required this.salario,
    required this.anios,
    required this.objetivo,
    this.continuidad = false,
  });

  Map<String, dynamic> aJson() => {
        'equipo': equipo,
        'salario': salario,
        'anios': anios,
        'objetivo': objetivo,
        'continuidad': continuidad,
      };

  factory OfertaLaboralEntrenador.desdeJson(Map<String, dynamic> json) =>
      OfertaLaboralEntrenador(
        equipo: json['equipo'] as String,
        salario: json['salario'] as int,
        anios: json['anios'] as int,
        objetivo: json['objetivo'] as int,
        continuidad: json['continuidad'] as bool? ?? false,
      );
}

({int prestigio, int confianza, int diferencia}) evaluarTemporadaTecnico({
  required int prestigio,
  required int confianza,
  required int objetivo,
  required int victorias,
  required bool plazoCumplido,
  required bool titulo,
}) {
  final diferencia = victorias - objetivo;
  // En un reto plurianual se tolera una reconstruccion en curso, no se
  // exige el resultado del ultimo ano desde el primer octubre.
  final ajuste = diferencia >= 0
      ? 8 + (diferencia ~/ 2).clamp(0, 7)
      : plazoCumplido
          ? (diferencia * 2).clamp(-25, 0)
          : diferencia.clamp(-12, 0);
  return (
    prestigio: (prestigio + (diferencia ~/ 2).clamp(-7, 9) +
            (titulo ? 15 : 0))
        .clamp(0, 100),
    confianza: (confianza + ajuste + (titulo ? 12 : 0)).clamp(0, 100),
    diferencia: diferencia,
  );
}

/// La afinidad y el rendimiento relativo importan tanto como el nivel de
/// plantilla. Solo se consideran vacantes reales, nunca un campeon.
class VacanteLaboral {
  final String equipo;
  final int objetivo;
  final int victorias;
  final int? afinidad;
  final int sueldoMaximo;
  const VacanteLaboral({
    required this.equipo,
    required this.objetivo,
    required this.victorias,
    required this.sueldoMaximo,
    this.afinidad,
  });
}

List<OfertaLaboralEntrenador> seleccionarOfertasLaborales({
  required List<VacanteLaboral> vacantes,
  required int prestigio,
  required int victoriasUsuario,
  required HabilidadesEntrenador habilidades,
  required int salarioPretendido,
  required String? campeon,
}) {
  double atractivo(VacanteLaboral v) =>
      0.45 * (v.afinidad ?? 50) +
      0.65 * prestigio +
      0.6 * (victoriasUsuario - v.victorias) +
      1.4 * habilidades.nivel(HabilidadEntrenador.labia) -
      1.1 * (v.objetivo - 30).clamp(0, 30);

  final candidatos = vacantes
      .where((v) => v.equipo != campeon && atractivo(v) >= 20)
      .toList()
    ..sort((a, b) {
      final comparacion = atractivo(b).compareTo(atractivo(a));
      return comparacion == 0 ? a.equipo.compareTo(b.equipo) : comparacion;
    });
  // Es una cantidad habitual, no una garantia falsa si no hay puestos.
  return [
    for (final v in candidatos.take(prestigio >= 65 ? 4 : 3))
      OfertaLaboralEntrenador(
        equipo: v.equipo,
        salario: salarioPretendido.clamp(0, v.sueldoMaximo),
        anios: prestigio >= 55 ? 3 : 2,
        objetivo: v.objetivo,
      ),
  ];
}

const maximoAjusteObjetivo = 3;
int margenPorObjetivo(int cambioVictorias) =>
    cambioVictorias.clamp(0, maximoAjusteObjetivo) * 1000000;
enum AvisoLaboral { ninguno, advertencia, despedido }

/// Una mala racha no basta: hacen falta varias revisiones y una advertencia
/// con tiempo para remontar. El azar recibe una semilla de la partida.
({int confianza, int avisoEn, AvisoLaboral aviso}) revisarRendimientoTecnico({
  required int confianza,
  required int jugados,
  required int victorias,
  required int objetivo,
  required int avisoEn,
  required double azar,
}) {
  final deficit = jugados == 0 ? 0 : objetivo - (82 * victorias / jugados);
  if (jugados < 24) {
    return (confianza: confianza, avisoEn: avisoEn, aviso: AvisoLaboral.ninguno);
  }
  final nueva = (confianza + (deficit >= 14 ? -8 : deficit >= 7 ? -3 : 3))
      .clamp(0, 100);
  if (deficit < 7) {
    return (confianza: nueva, avisoEn: 0, aviso: AvisoLaboral.ninguno);
  }
  if (avisoEn == 0 && deficit >= 14 && nueva <= 38) {
    return (confianza: nueva, avisoEn: jugados, aviso: AvisoLaboral.advertencia);
  }
  if (avisoEn > 0 && jugados - avisoEn >= 12 && jugados >= 40 &&
      deficit >= 18 && nueva <= 18 && azar < 0.15) {
    return (confianza: nueva, avisoEn: avisoEn, aviso: AvisoLaboral.despedido);
  }
  return (confianza: nueva, avisoEn: avisoEn, aviso: AvisoLaboral.ninguno);
}
