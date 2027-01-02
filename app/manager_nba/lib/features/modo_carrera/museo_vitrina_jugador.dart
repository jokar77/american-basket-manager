import 'package:material_ui/material_ui.dart';

import '../../domain/patrimonio_jugador_repository.dart';
import '../../domain/seleccion_nacional.dart' show PuestoSeleccion, medallas;

Color colorSalaMuseoJugador(SalaMuseoJugador sala) => switch (sala) {
  SalaMuseoJugador.campeones => const Color(0xFFEAC47B),
  SalaMuseoJugador.premios => const Color(0xFFE9A66A),
  SalaMuseoJugador.fama => const Color(0xFFD8B65B),
  SalaMuseoJugador.records => const Color(0xFF75DBD3),
  SalaMuseoJugador.camisetas => const Color(0xFF79B5F5),
  SalaMuseoJugador.internacional => const Color(0xFF91D6A4),
  SalaMuseoJugador.temporadas => const Color(0xFFBCAAF3),
  SalaMuseoJugador.inmortalidad => const Color(0xFFE8DBB8),
};

Color metalMuseoJugador(int nivel) => switch (nivel) {
  1 => const Color(0xFFC79565),
  2 => const Color(0xFFB8D3E5),
  _ => const Color(0xFFF0CB75),
};

/// Una vitrina propia para cada tipo de pieza; las mejoras cambian tanto
/// la escenografía como el acabado. No necesita imágenes externas ni logos.
class VitrinaMuseoJugador extends StatelessWidget {
  const VitrinaMuseoJugador({
    super.key,
    required this.sala,
    required this.nivel,
    this.dorsal,
    this.puestoSeleccion,
  });

  final SalaMuseoJugador sala;
  final int nivel;
  final String? dorsal;
  final PuestoSeleccion? puestoSeleccion;

  @override
  Widget build(BuildContext context) {
    final metal = metalMuseoJugador(nivel);
    final acento = colorSalaMuseoJugador(sala);
    final lado = nivel == 1 ? 76.0 : nivel == 2 ? 94.0 : 110.0;
    final marco = BorderRadius.circular(nivel == 3 ? 10 : 5);
    return ExcludeSemantics(
      child: Container(
        key: ValueKey('vitrina-${sala.name}-$nivel'),
        width: lado,
        height: lado + 8,
        decoration: BoxDecoration(
          borderRadius: marco,
          border: Border.all(color: metal.withValues(alpha: .8), width: nivel == 3 ? 2 : 1),
          gradient: RadialGradient(
            center: const Alignment(0, -.62),
            radius: .96,
            colors: [
              Color.lerp(const Color(0xFF131C2C), acento, nivel == 1 ? .12 : .27)!,
              const Color(0xFF101621),
              const Color(0xFF080D15),
            ],
          ),
          boxShadow: [
            if (nivel > 1)
              BoxShadow(color: metal.withValues(alpha: nivel == 3 ? .22 : .09),
                  blurRadius: nivel == 3 ? 14 : 6),
          ],
        ),
        child: ClipRRect(
          borderRadius: marco,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: CustomPaint(
                painter: _ObjetoMuseoPainter(sala, nivel, acento, metal, puestoSeleccion),
              )),
              if (sala == SalaMuseoJugador.camisetas && dorsal != null)
                Positioned(
                  top: lado * .43,
                  child: Text(dorsal!, style: TextStyle(
                    color: const Color(0xFFF7F0DE), fontSize: lado * .19,
                    fontWeight: FontWeight.bold,
                  )),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ObjetoMuseoPainter extends CustomPainter {
  const _ObjetoMuseoPainter(this.sala, this.nivel, this.acento, this.metal, this.puestoSeleccion);
  final SalaMuseoJugador sala;
  final int nivel;
  final Color acento;
  final Color metal;
  final PuestoSeleccion? puestoSeleccion;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 110);
    final claro = Color.lerp(metal, Colors.white, .57)!;
    final oscuro = Color.lerp(metal, const Color(0xFF171522), .63)!;
    Paint solido(Color color) => Paint()..color = color;
    Paint brillo(Rect area) => Paint()..shader = LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [oscuro, claro, metal, oscuro],
      stops: const [0, .28, .52, 1],
    ).createShader(area);
    void rect(double x, double y, double w, double h, Paint p) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), p);
    void oval(double x, double y, double w, double h, Paint p) =>
        canvas.drawOval(Rect.fromLTWH(x, y, w, h), p);
    void linea(double x, double y, double x2, double y2, Color c, double ancho) =>
        canvas.drawLine(Offset(x,y), Offset(x2,y2), Paint()
          ..color = c ..strokeWidth = ancho ..strokeCap = StrokeCap.round);
    void redondo(double x, double y, double w, double h, double r, Paint p) =>
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h),
          Radius.circular(r)), p);
    final pieza = brillo(const Rect.fromLTWH(20, 17, 60, 67));

    // Luz de techo, cristal y pedestal; en el nivel máximo hay un segundo
    // zócalo de mármol con ribetes dorados.
    if (nivel > 1) {
      final luz = Path()..moveTo(37, 2)..lineTo(63, 2)
        ..lineTo(88, 88)..lineTo(12, 88)..close();
      canvas.drawPath(luz, Paint()..shader = LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [acento.withValues(alpha: .23), acento.withValues(alpha: 0)],
      ).createShader(const Rect.fromLTWH(10, 0, 80, 90)));
      redondo(38, 6, 24, 3, 1.5, solido(claro));
    }
    oval(18, 83, 64, 10, solido(const Color(0x99050910)));
    final base = nivel == 1 ? const Color(0xFF553A30) :
        nivel == 2 ? const Color(0xFF3C4B5D) : const Color(0xFFDDD7CB);
    redondo(20, 84, 60, 10, 2, solido(base));
    rect(21, 84, 58, 2, solido(metal));
    if (nivel == 3) {
      redondo(14, 94, 72, 7, 2, brillo(const Rect.fromLTWH(14,94,72,7)));
      linea(29, 86, 35, 91, const Color(0xFF8A817B), .7);
      linea(59, 85, 65, 92, const Color(0xFF8A817B), .7);
    }

    switch (sala) {
      case SalaMuseoJugador.campeones:
        // Copa de campeonato con asas, copa, tallo y peana.
        final asas = Paint()..style = PaintingStyle.stroke..strokeWidth = 5
          ..color = metal;
        oval(19, 26, 28, 27, asas);
        oval(53, 26, 28, 27, asas);
        final copa = Path()..moveTo(29, 23)..lineTo(71, 23)
          ..quadraticBezierTo(71, 51, 56, 59)
          ..lineTo(53, 62)..lineTo(47, 62)..lineTo(44, 59)
          ..quadraticBezierTo(29, 51, 29, 23)..close();
        canvas.drawPath(copa, pieza);
        oval(29, 19, 42, 9, solido(claro));
        oval(33, 21, 34, 5, solido(oscuro));
        rect(46, 59, 8, 17, pieza);
        redondo(34, 74, 32, 9, 2, pieza);
        break;
      case SalaMuseoJugador.premios:
        // Trofeo individual: estrella sobre una columna pulida.
        final estrella = Path()..moveTo(50, 14)..lineTo(58, 32)
          ..lineTo(78, 34)..lineTo(63, 48)..lineTo(67, 67)
          ..lineTo(50, 57)..lineTo(33, 67)..lineTo(37, 48)
          ..lineTo(22, 34)..lineTo(42, 32)..close();
        canvas.drawPath(estrella, pieza);
        rect(46, 57, 8, 19, pieza);
        redondo(35, 75, 30, 8, 2, pieza);
        break;
      case SalaMuseoJugador.fama:
        // Placa con relieve, perfil laureado y grabado.
        redondo(25, 16, 50, 67, 4, pieza);
        redondo(29, 20, 42, 59, 2, solido(const Color(0xFF242331)));
        oval(38, 25, 24, 24, pieza);
        oval(46, 29, 8, 8, solido(oscuro));
        oval(41, 37, 18, 9, solido(oscuro));
        for (var i = 0; i < 3; i++) {
          linea(36, 57.0 + i * 6, 64, 57.0 + i * 6, metal, 1.6);
        }
        break;
      case SalaMuseoJugador.records:
        redondo(20, 22, 60, 60, 4, pieza);
        redondo(24, 26, 52, 52, 2, solido(const Color(0xFF122731)));
        for (var i = 0; i < 4; i++) {
          linea(29, 37.0 + i * 10, 71, 37.0 + i * 10,
            acento.withValues(alpha: .20), .6);
          final altura = [13.0, 20.0, 29.0, 38.0][i];
          redondo(31.0 + i * 10, 72.0 - altura, 7, altura, 1, solido(acento));
        }
        break;
      case SalaMuseoJugador.camisetas:
        // Camiseta de tirantes enmarcada, con dorsal de la carrera.
        redondo(21, 14, 58, 69, 3, pieza);
        redondo(25, 18, 50, 61, 2, solido(const Color(0xFF122034)));
        final camiseta = Path()..moveTo(37, 24)..lineTo(44, 24)
          ..quadraticBezierTo(50, 34, 56, 24)..lineTo(63, 24)
          ..quadraticBezierTo(61, 37, 70, 41)..lineTo(68, 74)
          ..lineTo(32, 74)..lineTo(30, 41)
          ..quadraticBezierTo(39, 37, 37, 24)..close();
        canvas.drawPath(camiseta, solido(acento.withValues(alpha: .78)));
        canvas.drawPath(camiseta, Paint()..style = PaintingStyle.stroke
          ..color = claro..strokeWidth = 1.5);
        linea(35, 45, 37, 71, claro, 1.6);
        linea(65, 45, 63, 71, claro, 1.6);
        break;
      case SalaMuseoJugador.internacional:
        // Las participaciones sin medalla son un diploma, nunca una medalla.
        if (puestoSeleccion != null && !medallas.contains(puestoSeleccion)) {
          redondo(21, 19, 58, 64, 3, pieza);
          redondo(25, 23, 50, 56, 1, solido(const Color(0xFFF0E8D5)));
          rect(25, 23, 50, 10, solido(const Color(0xFF376D83)));
          oval(43, 36, 14, 14, Paint()..color = const Color(0xFF385F58)
            ..style = PaintingStyle.stroke..strokeWidth = 1.4);
          linea(45, 43, 55, 43, const Color(0xFF385F58), 1);
          linea(50, 38, 50, 48, const Color(0xFF385F58), 1);
          for (var i = 0; i < 3; i++) {
            linea(33, 56.0 + i * 6, 67, 56.0 + i * 6,
                const Color(0xFF68796C), 1.3);
          }
          break;
        }
        // El metal de la medalla depende del podio real, no del nivel de
        // su vitrina (una medalla de oro sigue siendo oro en nivel 1).
        final metalMedalla = switch (puestoSeleccion) {
          PuestoSeleccion.oro => const Color(0xFFF4C453),
          PuestoSeleccion.plata => const Color(0xFFC9D8E9),
          PuestoSeleccion.bronce => const Color(0xFFC3814D),
          _ => metal,
        };
        final luzMedalla = Color.lerp(metalMedalla, Colors.white, .57)!;
        final sombraMedalla = Color.lerp(metalMedalla, const Color(0xFF252132), .55)!;
        final acabadoMedalla = Paint()..shader = LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [sombraMedalla, luzMedalla, metalMedalla, sombraMedalla],
        ).createShader(const Rect.fromLTWH(31,45,38,38));
        final cinta = Path()..moveTo(27, 16)..lineTo(43, 16)..lineTo(57, 49)
          ..lineTo(45, 55)..close();
        canvas.drawPath(cinta, solido(acento));
        final cinta2 = Path()..moveTo(57, 16)..lineTo(73, 16)..lineTo(55, 55)
          ..lineTo(43, 49)..close();
        canvas.drawPath(cinta2, solido(const Color(0xFF376D83)));
        oval(31, 45, 38, 38, acabadoMedalla);
        oval(37, 51, 26, 26, Paint()..style = PaintingStyle.stroke
          ..strokeWidth = 1.3..color = sombraMedalla);
        oval(43, 57, 14, 14, solido(luzMedalla));
        break;
      case SalaMuseoJugador.temporadas:
        // Panel conmemorativo de calendario y partidos.
        redondo(23, 23, 54, 60, 4, pieza);
        redondo(27, 32, 46, 47, 2, solido(const Color(0xFF24233A)));
        linea(35, 18, 35, 29, claro, 4);
        linea(65, 18, 65, 29, claro, 4);
        for (var f = 0; f < 4; f++) {
          for (var c = 0; c < 5; c++) {
            redondo(31.0 + c * 8, 38.0 + f * 9, 5, 6, 1,
              solido((c + f) % 4 == 0 ? claro : acento.withValues(alpha: .65)));
          }
        }
        break;
      case SalaMuseoJugador.inmortalidad:
        // Estatua de un jugador en pose de tiro, con balón y base propia.
        oval(42, 20, 16, 17, pieza);
        final torso = Path()..moveTo(44, 36)..lineTo(57, 35)
          ..lineTo(62, 53)..lineTo(57, 64)..lineTo(45, 64)
          ..lineTo(39, 47)..close();
        canvas.drawPath(torso, pieza);
        final brazo = Paint()..style = PaintingStyle.stroke..strokeWidth = 7
          ..color = metal..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
        canvas.drawPath(Path()..moveTo(42, 39)..lineTo(30, 30)..lineTo(40, 16), brazo);
        canvas.drawPath(Path()..moveTo(57, 39)..lineTo(68, 24)..lineTo(59, 12), brazo);
        oval(42, 4, 17, 17, pieza);
        linea(48, 62, 42, 79, metal, 8);
        linea(55, 62, 62, 79, metal, 8);
        redondo(34, 79, 33, 5, 1, pieza);
        break;
    }
    if (nivel > 1) {
      linea(17, 13, 17, 72, Colors.white.withValues(alpha: .11), 1.2);
      linea(83, 22, 83, 61, Colors.white.withValues(alpha: .08), .8);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ObjetoMuseoPainter oldDelegate) =>
      oldDelegate.sala != sala || oldDelegate.nivel != nivel ||
      oldDelegate.acento != acento || oldDelegate.metal != metal ||
      oldDelegate.puestoSeleccion != puestoSeleccion;
}
