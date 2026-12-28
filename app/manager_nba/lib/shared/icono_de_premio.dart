import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/tipo_premio.dart';

/// El trofeo de cada premio, dibujado para el juego (los de la NBA no se
/// pueden usar): la misma peana para todos y encima lo que premia cada uno.
class IconoDePremio extends StatelessWidget {
  final TipoPremio premio;
  final double tamano;

  const IconoDePremio({super.key, required this.premio, this.tamano = 56});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(tamano), painter: _PintorDePremio(premio));
}

/// Todo en una cuadrícula de 100x100: la figura arriba, centrada en (50, 40)
/// y la peana de 78 para abajo.
class _PintorDePremio extends CustomPainter {
  final TipoPremio premio;

  const _PintorDePremio(this.premio);

  static const _tinta = Color(0xFF3A2408);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final plata = premio == TipoPremio.segundoQuinteto;
    final metal = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: plata
            ? const [Color(0xFFF1F4F7), Color(0xFF8D98A5)]
            : const [Color(0xFFFFE28A), Color(0xFFC98A0E)],
      ).createShader(const Rect.fromLTWH(10, 5, 80, 90));

    _peana(canvas, metal);
    switch (premio) {
      case TipoPremio.mvp:
        _balon(canvas, const Offset(50, 49), 22);
        _corona(canvas, metal);
      case TipoPremio.mejorDefensor:
        _escudo(canvas, metal);
        _balon(canvas, const Offset(50, 37), 14);
      case TipoPremio.rookieDelAno:
        _brote(canvas);
        _balon(canvas, const Offset(50, 56), 15);
      case TipoPremio.masMejorado:
        _escalera(canvas, metal);
      case TipoPremio.primerQuinteto || TipoPremio.segundoQuinteto:
        _quinteto(canvas, metal);
      case TipoPremio.mvpAllStar:
        canvas.drawPath(_estrella(const Offset(50, 41), 35), metal);
        _balon(canvas, const Offset(50, 42), 13);
      case TipoPremio.mvpRisingStars:
        _estela(canvas);
        canvas.drawPath(_estrella(const Offset(62, 32), 24), metal);
      case TipoPremio.allStar:
        canvas.drawPath(_estrella(const Offset(50, 41), 35), metal);
      case TipoPremio.mvpFinales:
        _copa(canvas, metal);
        _balon(canvas, const Offset(50, 19), 14);
    }
  }

  void _peana(Canvas canvas, Paint metal) {
    canvas.drawRect(const Rect.fromLTWH(44, 66, 12, 14), metal);
    canvas.drawPath(
      Path()
        ..moveTo(31, 78)
        ..lineTo(69, 78)
        ..lineTo(76, 97)
        ..lineTo(24, 97)
        ..close(),
      Paint()..color = const Color(0xFF5B3A1E),
    );
    canvas.drawRect(const Rect.fromLTWH(38, 84, 24, 7), metal);
  }

  void _balon(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFE8742C));
    final costura = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.11;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawLine(c - Offset(r, 0), c + Offset(r, 0), costura);
    canvas.drawLine(c - Offset(0, r), c + Offset(0, r), costura);
    canvas.drawCircle(c - Offset(r * 1.35, 0), r * 0.95, costura);
    canvas.drawCircle(c + Offset(r * 1.35, 0), r * 0.95, costura);
    canvas.restore();
    canvas.drawCircle(c, r, costura);
  }

  void _corona(Canvas canvas, Paint metal) {
    canvas.drawPath(
      Path()
        ..moveTo(28, 32)
        ..lineTo(23, 9)
        ..lineTo(38, 19)
        ..lineTo(50, 3)
        ..lineTo(62, 19)
        ..lineTo(77, 9)
        ..lineTo(72, 32)
        ..close(),
      metal,
    );
    final gema = Paint()..color = const Color(0xFFC8313B);
    for (final x in const [38.0, 50.0, 62.0]) {
      canvas.drawCircle(Offset(x, 26), 2.8, gema);
    }
  }

  Path _formaDeEscudo(double s) => Path()
    ..moveTo(50, 40 - 34 * s)
    ..quadraticBezierTo(50 + 16 * s, 40 - 24 * s, 50 + 31 * s, 40 - 25 * s)
    ..quadraticBezierTo(50 + 34 * s, 40 + 16 * s, 50, 40 + 34 * s)
    ..quadraticBezierTo(50 - 34 * s, 40 + 16 * s, 50 - 31 * s, 40 - 25 * s)
    ..quadraticBezierTo(50 - 16 * s, 40 - 24 * s, 50, 40 - 34 * s)
    ..close();

  void _escudo(Canvas canvas, Paint metal) {
    canvas.drawPath(_formaDeEscudo(1), metal);
    canvas.drawPath(
        _formaDeEscudo(0.8), Paint()..color = const Color(0xFF1F4E8C));
  }

  /// Un brote que sale del balón: acaba de empezar.
  void _brote(Canvas canvas) {
    final verde = Paint()..color = const Color(0xFF3FA65A);
    canvas.drawPath(
      Path()
        ..moveTo(50, 44)
        ..quadraticBezierTo(51, 32, 50, 26),
      Paint()
        ..color = const Color(0xFF2B7A40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(50, 32)
        ..quadraticBezierTo(24, 34, 18, 9)
        ..quadraticBezierTo(46, 6, 50, 32)
        ..moveTo(50, 28)
        ..quadraticBezierTo(76, 28, 82, 4)
        ..quadraticBezierTo(54, 2, 50, 28),
      verde,
    );
  }

  /// Tres escalones y la flecha hacia arriba.
  void _escalera(Canvas canvas, Paint metal) {
    for (final (i, alto) in const [14.0, 26.0, 38.0].indexed) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(20 + i * 21, 68 - alto, 18, alto),
            const Radius.circular(2)),
        metal,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(18, 40)
        ..lineTo(40, 26)
        ..lineTo(66, 11),
      Paint()
        ..color = const Color(0xFF3FA65A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(60, 2)
        ..lineTo(81, 3)
        ..lineTo(71, 21)
        ..close(),
      Paint()..color = const Color(0xFF3FA65A),
    );
  }

  /// Los cinco en pista, uno por puesto.
  void _quinteto(Canvas canvas, Paint metal) {
    const puestos = [
      Offset(50, 12),
      Offset(20, 28),
      Offset(80, 28),
      Offset(33, 56),
      Offset(67, 56),
    ];
    final linea = Paint()
      ..color = const Color(0xFF7C8794)
      ..strokeWidth = 3;
    for (final (a, b) in const [(0, 1), (0, 2), (1, 3), (2, 4), (3, 4)]) {
      canvas.drawLine(puestos[a], puestos[b], linea);
    }
    for (final p in puestos) {
      canvas.drawCircle(p, 11, metal);
      canvas.drawCircle(p, 4, Paint()..color = _tinta);
    }
  }

  void _estela(Canvas canvas) {
    final trazo = Paint()
      ..color = const Color(0xFFF08A3C)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(42, 38), const Offset(16, 56), trazo);
    canvas.drawLine(const Offset(50, 48), const Offset(28, 66), trazo);
    canvas.drawLine(const Offset(38, 25), const Offset(17, 36), trazo);
  }

  void _copa(Canvas canvas, Paint metal) {
    final asa = Paint()
      ..shader = metal.shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawCircle(const Offset(26, 43), 10, asa);
    canvas.drawCircle(const Offset(74, 43), 10, asa);
    canvas.drawPath(
      Path()
        ..moveTo(26, 30)
        ..lineTo(74, 30)
        ..quadraticBezierTo(73, 60, 50, 68)
        ..quadraticBezierTo(27, 60, 26, 30)
        ..close(),
      metal,
    );
  }

  Path _estrella(Offset c, double r) {
    final puntos = [
      for (var i = 0; i < 10; i++)
        c +
            Offset.fromDirection(
                -pi / 2 + i * pi / 5, i.isEven ? r : r * 0.45),
    ];
    return Path()..addPolygon(puntos, true);
  }

  @override
  bool shouldRepaint(_PintorDePremio anterior) => anterior.premio != premio;
}
