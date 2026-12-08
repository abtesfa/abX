import 'package:flutter/material.dart';

/// The abX mark: a folder behind a shield with a padlock.
class VaultLogo extends StatelessWidget {
  const VaultLogo({
    super.key,
    required this.size,
    required this.color,
    required this.holeColor,
  });

  final double size;
  final Color color;

  /// Colour of the keyhole (should match whatever is behind the logo).
  final Color holeColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _VaultLogoPainter(color, holeColor)),
    );
  }
}

class _VaultLogoPainter extends CustomPainter {
  _VaultLogoPainter(this.color, this.holeColor);
  final Color color;
  final Color holeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    // Folder (behind the shield)
    final folder = Path()
      ..moveTo(w * 0.08, h * 0.6)
      ..lineTo(w * 0.08, h * 0.12)
      ..quadraticBezierTo(w * 0.08, h * 0.05, w * 0.15, h * 0.05)
      ..lineTo(w * 0.38, h * 0.05)
      ..lineTo(w * 0.47, h * 0.16)
      ..lineTo(w * 0.85, h * 0.16)
      ..quadraticBezierTo(w * 0.92, h * 0.16, w * 0.92, h * 0.23)
      ..lineTo(w * 0.92, h * 0.6);
    canvas.drawPath(folder, stroke);

    // Inner folder flap line
    final flap = Path()
      ..moveTo(w * 0.2, h * 0.3)
      ..lineTo(w * 0.2, h * 0.24)
      ..lineTo(w * 0.8, h * 0.24)
      ..lineTo(w * 0.8, h * 0.3);
    canvas.drawPath(flap, stroke..strokeWidth = w * 0.035);
    stroke.strokeWidth = w * 0.05;

    // Shield
    final shield = Path()
      ..moveTo(w * 0.14, h * 0.34)
      ..lineTo(w * 0.86, h * 0.34)
      ..lineTo(w * 0.86, h * 0.6)
      ..quadraticBezierTo(w * 0.86, h * 0.82, w * 0.5, h * 0.97)
      ..quadraticBezierTo(w * 0.14, h * 0.82, w * 0.14, h * 0.6)
      ..close();
    canvas.drawPath(shield, stroke);

    // Padlock shackle
    final shackle = Path()
      ..moveTo(w * 0.42, h * 0.6)
      ..lineTo(w * 0.42, h * 0.55)
      ..arcToPoint(
        Offset(w * 0.58, h * 0.55),
        radius: Radius.circular(w * 0.08),
        clockwise: true,
      )
      ..lineTo(w * 0.58, h * 0.6);
    canvas.drawPath(shackle, stroke..strokeWidth = w * 0.04);

    // Padlock body
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.67),
        width: w * 0.26,
        height: h * 0.18,
      ),
      Radius.circular(w * 0.03),
    );
    canvas.drawRRect(body, fill);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.665),
      w * 0.02,
      Paint()..color = holeColor,
    );
  }

  @override
  bool shouldRepaint(covariant _VaultLogoPainter old) =>
      old.color != color || old.holeColor != holeColor;
}
