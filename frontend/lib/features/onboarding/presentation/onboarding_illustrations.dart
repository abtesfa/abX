import 'dart:math' as math;
import 'package:flutter/material.dart';

const double kIllustrationWidth = 300;
const double kIllustrationHeight = 290;

class _Palette {
  static const orange = Color(0xFFFF7417);
  static const orangeDark = Color(0xFFE9570B);
  static const orangeLight = Color(0xFFFFA34D);
  static const peach = Color(0xFFFFD9C2);
  static const peachLight = Color(0xFFFFEBDD);
  static const dark = Color(0xFF171A20);
  static const darkLight = Color(0xFF303640);
  static const darkMid = Color(0xFF252B34);
  static const skin = Color(0xFF9A6247);
  static const skinLight = Color(0xFFC0805C);
  static const white = Color(0xFFF8F5F2);
}

Paint _paint(
  Color color, {
  PaintingStyle style = PaintingStyle.fill,
  double strokeWidth = 1,
}) {
  return Paint()
    ..color = color
    ..style = style
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
}

void _roundRect(
  Canvas canvas,
  Rect rect,
  double radius,
  Paint paint,
) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    paint,
  );
}

void _gradientRect(
  Canvas canvas,
  Rect rect,
  double radius,
  List<Color> colors,
) {
  _roundRect(
    canvas,
    rect,
    radius,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect),
  );
}

void _ellipse(
  Canvas canvas,
  Rect rect,
  Color color,
) {
  canvas.drawOval(rect, _paint(color));
}

void _line(
  Canvas canvas,
  Offset a,
  Offset b,
  Color color,
  double width,
) {
  canvas.drawLine(a, b, _paint(color, style: PaintingStyle.stroke, strokeWidth: width));
}

void _shadow(
  Canvas canvas,
  Rect rect,
  Color color,
  double blur,
) {
  canvas.drawOval(
    rect,
    Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
}

void _textLine(
  Canvas canvas,
  Offset position,
  double width,
) {
  _roundRect(
    canvas,
    Rect.fromLTWH(position.dx, position.dy, width, 3),
    2,
    _paint(const Color(0xFFB7B7B7)),
  );
}

// ---------------------------------------------------------------------
// Reusable decorative objects

void _drawWindow(Canvas canvas, double x, double y) {
  final rect = Rect.fromLTWH(x, y, 70, 112);

  _shadow(
    canvas,
    Rect.fromLTWH(x - 2, y + 5, 75, 115),
    Colors.black.withAlpha(100),
    8,
  );

  _gradientRect(
    canvas,
    rect,
    2,
    const [Color(0xFFFFFFFF), Color(0xFFD6D8DE)],
  );

  canvas.drawRect(
    Rect.fromLTWH(x + 5, y + 5, 60, 102),
    _paint(const Color(0xFFF8F8FA)),
  );

  _line(canvas, Offset(x + 35, y + 5), Offset(x + 35, y + 107),
      const Color(0xFFC5C8CE), 2);

  _line(canvas, Offset(x + 5, y + 39), Offset(x + 65, y + 39),
      const Color(0xFFC5C8CE), 2);

  _line(canvas, Offset(x + 5, y + 73), Offset(x + 65, y + 73),
      const Color(0xFFC5C8CE), 2);
}

void _drawPlant(Canvas canvas, Offset position, {double scale = 1}) {
  canvas.save();
  canvas.translate(position.dx, position.dy);
  canvas.scale(scale);

  // Leaves
  final leaf = _paint(const Color(0xFFFF781B));

  canvas.drawOval(
    Rect.fromCenter(center: const Offset(18, 12), width: 17, height: 37),
    leaf,
  );

  canvas.save();
  canvas.rotate(-0.7);
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(30, 8), width: 14, height: 32),
    _paint(const Color(0xFFFF9A36)),
  );
  canvas.restore();

  canvas.save();
  canvas.rotate(0.7);
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(8, 8), width: 14, height: 32),
    leaf,
  );
  canvas.restore();

  _line(canvas, const Offset(18, 20), const Offset(18, 50),
      const Color(0xFFB95C1B), 2);

  // Pot
  final pot = Path()
    ..moveTo(3, 49)
    ..lineTo(33, 49)
    ..lineTo(28, 75)
    ..quadraticBezierTo(18, 82, 8, 75)
    ..close();

  canvas.drawPath(
    pot,
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFA45A), Color(0xFFE65B12)],
      ).createShader(const Rect.fromLTWH(3, 49, 30, 30)),
  );

  canvas.restore();
}

void _drawFileIcon(
  Canvas canvas,
  Offset position,
  IconData icon,
) 
{void drawCategoryCard(
  Canvas canvas,
  double x,
  double y,
  String label,
  IconData icon,
) {
  canvas.save();
  canvas.translate(x, y);

  // Card shadow
  _shadow(
    canvas,
    const Rect.fromLTWH(0, 2, 55, 30),
    Colors.black.withAlpha(90),
    3,
  );

  // Card background
  _gradientRect(
    canvas,
    const Rect.fromLTWH(0, 0, 55, 30),
    8,
    const [
      Color(0xFFFFEBDD),
      Color(0xFFFFD5BB),
    ],
  );

  // Orange icon background
  _roundRect(
    canvas,
    const Rect.fromLTWH(4, 5, 20, 20),
    5,
    _paint(_Palette.orange),
  );

  // Material icon
  final iconPainter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: 13,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  iconPainter.layout();
  iconPainter.paint(canvas, const Offset(7.5, 8.5));

  // Feature name
  final textPainter = TextPainter(
    text: TextSpan(
      text: label,
      style: const TextStyle(
        color: Color(0xFF343434),
        fontSize: 7.5,
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  );

  textPainter.layout(maxWidth: 29);
  textPainter.paint(canvas, const Offset(26, 10));

  canvas.restore();
}
  canvas.save();
  canvas.translate(position.dx, position.dy);

  _shadow(
    canvas,
    const Rect.fromLTWH(0, 2, 36, 36),
    Colors.black.withAlpha(100),
    5,
  );

  _gradientRect(
    canvas,
    const Rect.fromLTWH(0, 0, 36, 36),
    8,
    const [_Palette.peachLight, _Palette.peach],
  );

  // Simple white file symbol.
  _roundRect(
    canvas,
    const Rect.fromLTWH(8, 7, 20, 22),
    3,
    _paint(_Palette.orange),
  );

  _line(canvas, const Offset(12, 14), const Offset(23, 14),
      Colors.white, 2);
  _line(canvas, const Offset(12, 19), const Offset(23, 19),
      Colors.white, 2);
  _line(canvas, const Offset(12, 24), const Offset(20, 24),
      Colors.white, 2);

  canvas.restore();
}

// ---------------------------------------------------------------------
// Reusable person illustration

class PersonFigure extends StatelessWidget {
  const PersonFigure({
    super.key,
    required this.top,
    this.bottom = const Color(0xFF252B34),
    this.hair = const Color(0xFF171719),
    this.legs = true,
  });

  final Color top;
  final Color bottom;
  final Color hair;
  final bool legs;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 130,
      child: CustomPaint(
        painter: _PersonPainter(top, bottom, hair, legs),
      ),
    );
  }
}

class _PersonPainter extends CustomPainter {
  const _PersonPainter(this.top, this.bottom, this.hair, this.legs);

  final Color top;
  final Color bottom;
  final Color hair;
  final bool legs;

  @override
  void paint(Canvas canvas, Size size) {
    // Hair behind the head
    canvas.drawOval(
      const Rect.fromLTWH(23, 3, 32, 38),
      _paint(hair),
    );

    // Neck
    _roundRect(
      canvas,
      const Rect.fromLTWH(33, 24, 12, 15),
      4,
      _paint(_Palette.skin),
    );

    // Head
    canvas.drawOval(
      const Rect.fromLTWH(25, 8, 27, 32),
      _paint(_Palette.skinLight),
    );

    // Hair fringe
    final fringe = Path()
      ..moveTo(24, 25)
      ..quadraticBezierTo(20, 5, 42, 6)
      ..quadraticBezierTo(57, 7, 54, 24)
      ..quadraticBezierTo(45, 12, 36, 19)
      ..quadraticBezierTo(30, 26, 24, 25)
      ..close();

    canvas.drawPath(fringe, _paint(hair));

    // Eyes
    canvas.drawCircle(const Offset(34, 27), 1.5, _paint(Colors.black));
    canvas.drawCircle(const Offset(45, 27), 1.5, _paint(Colors.black));

    // Smile
    canvas.drawArc(
      const Rect.fromLTWH(35, 29, 9, 6),
      0.2,
      2.2,
      false,
      _paint(const Color(0xFF603A2C), style: PaintingStyle.stroke, strokeWidth: 1),
    );

    // Body
    _gradientRect(
      canvas,
      const Rect.fromLTWH(20, 37, 39, 47),
      12,
      [top, Color.lerp(top, Colors.black, 0.16)!],
    );

    // Arm
    _line(canvas, const Offset(29, 48), const Offset(11, 68),
        top, 10);

    canvas.drawCircle(
      const Offset(10, 69),
      5,
      _paint(_Palette.skinLight),
    );

    _line(canvas, const Offset(52, 48), const Offset(66, 67),
        top, 9);

    canvas.drawCircle(
      const Offset(67, 68),
      5,
      _paint(_Palette.skinLight),
    );

    if (legs) {
      _gradientRect(
        canvas,
        const Rect.fromLTWH(23, 78, 16, 39),
        7,
        [bottom, Color.lerp(bottom, Colors.black, 0.2)!],
      );

      _gradientRect(
        canvas,
        const Rect.fromLTWH(43, 78, 16, 39),
        7,
        [bottom, Color.lerp(bottom, Colors.black, 0.2)!],
      );

      // Shoes
      _roundRect(
        canvas,
        const Rect.fromLTWH(17, 113, 26, 11),
        5,
        _paint(Colors.white),
      );

      _roundRect(
        canvas,
        const Rect.fromLTWH(41, 113, 26, 11),
        5,
        _paint(Colors.white),
      );

      _line(canvas, const Offset(23, 118), const Offset(35, 118),
          const Color(0xFFB9B9B9), 1);
      _line(canvas, const Offset(47, 118), const Offset(60, 118),
          const Color(0xFFB9B9B9), 1);
    }
  }

  @override
  bool shouldRepaint(covariant _PersonPainter oldDelegate) {
    return oldDelegate.top != top ||
        oldDelegate.bottom != bottom ||
        oldDelegate.hair != hair ||
        oldDelegate.legs != legs;
  }
}

// =====================================================================
// 1. DISCOVER ILLUSTRATION
// =====================================================================

class DiscoverIllustration extends StatelessWidget {
  const DiscoverIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: kIllustrationWidth,
      height: kIllustrationHeight,
      child: CustomPaint(
        painter: _DiscoverPainter(),
      ),
    );
  }
}

class _DiscoverPainter extends CustomPainter {
  const _DiscoverPainter();
  
void _drawCategoryCard(
  Canvas canvas,
  double x,
  double y,
  String label,
  IconData icon, {
  double width = 55,
}) {
  canvas.save();
  canvas.translate(x, y);

  // Card shadow
  _shadow(
    canvas,
    Rect.fromLTWH(0, 2, width, 30),
    Colors.black.withAlpha(70),
    3,
  );

  // Peach card background
  _gradientRect(
    canvas,
    Rect.fromLTWH(0, 0, width, 30),
    8,
    const [
      Color(0xFFFFEBDD),
      Color(0xFFFFD5BB),
    ],
  );

  // Orange icon container
  _roundRect(
    canvas,
    const Rect.fromLTWH(4, 5, 20, 20),
    5,
    _paint(_Palette.orange),
  );

  // Feature icon
  final iconPainter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: 13,
        color: Colors.white,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  iconPainter.layout();

  iconPainter.paint(
    canvas,
    Offset(
      14 - iconPainter.width / 2,
      15 - iconPainter.height / 2,
    ),
  );

  // Feature name
  final textPainter = TextPainter(
    text: TextSpan(
      text: label,
      style: const TextStyle(
        fontSize: 7,
        fontWeight: FontWeight.bold,
        color: Color(0xFF202020),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '...',
  );

  textPainter.layout(maxWidth: width - 30);

  textPainter.paint(
    canvas,
    Offset(28, (30 - textPainter.height) / 2),
  );

  canvas.restore();
}

  @override
  void paint(Canvas canvas, Size size) {
    // Floor shadow
    _shadow(
      canvas,
      const Rect.fromLTWH(14, 258, 272, 22),
      Colors.black.withAlpha(100),
      10,
    );

    _ellipse(
      canvas,
      const Rect.fromLTWH(15, 263, 270, 13),
      const Color(0xFFF7F3F0),
    );

    // Large floating map
    final map = Path()
      ..moveTo(43, 48)
      ..lineTo(229, 43)
      ..lineTo(275, 164)
      ..lineTo(20, 164)
      ..close();

    canvas.drawPath(
      map,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFA13E),
            Color(0xFFFF7015),
            Color(0xFFE9570A),
          ],
        ).createShader(const Rect.fromLTWH(20, 43, 255, 121)),
    );

    // Map folds
    final fold = _paint(
      const Color(0xFFFFD0A8),
      style: PaintingStyle.stroke,
      strokeWidth: 3,
    );

    canvas.drawPath(
      Path()
        ..moveTo(43, 48)
        ..lineTo(76, 164)
        ..lineTo(20, 164,
        ),
      fold,
    );

    canvas.drawPath(
      Path()
        ..moveTo(112, 46)
        ..lineTo(130, 164)
        ..moveTo(183, 44)
        ..lineTo(211, 164)
        ..moveTo(25, 151)
        ..lineTo(260, 147),
      fold,
    );

    

    // ---------------------------------------------------------------
    // SEVEN ABX FEATURE CATEGORIES
    // ---------------------------------------------------------------

    // Top row
    _drawCategoryCard(canvas, 29, 38, 'Photos', Icons.photo);
    _drawCategoryCard(canvas, 201, 38, 'Links', Icons.link);

    // Middle row
    _drawCategoryCard(canvas, 0, 83, 'Videos', Icons.videocam);
    _drawCategoryCard(canvas, 105, 83, 'Collections', Icons.collections);
    _drawCategoryCard(canvas, 230, 83, 'Folders', Icons.folder);

    // Bottom row
    _drawCategoryCard(canvas, 20, 128, 'Notes', Icons.note_alt);
    _drawCategoryCard(canvas, 210, 128, 'To-Do', Icons.check_circle);

    
    
// ---------------------------------------------------------------
// MAP CONNECTIONS
// ---------------------------------------------------------------

final connectionPaint = Paint()
  ..color = const Color(0xFF17191D)
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2.5
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

final connections = Path()

  // Photos to Collections
  ..moveTo(56, 68)
  ..lineTo(56, 91)
  ..quadraticBezierTo(56, 105, 119, 105)
  ..lineTo(150, 105)

  // Links to Collections
  ..moveTo(221, 68)
  ..lineTo(221, 91)
  ..quadraticBezierTo(221, 105, 201, 105)
  ..lineTo(150, 105)

  // Videos to Collections
  ..moveTo(55, 98)
  ..lineTo(90, 98)
  ..quadraticBezierTo(105, 98, 112, 105)
  ..lineTo(150, 105)

  // Folders to Collections
  ..moveTo(230, 113)
  ..lineTo(195, 113)
  ..quadraticBezierTo(188, 113, 188, 105)
  ..lineTo(140, 105)

  // Collections to Notes
  ..moveTo(150, 105)
  ..lineTo(150, 148)
  ..lineTo(75, 148)

  // Collections to To-Do
  ..moveTo(150, 105)
  ..lineTo(150, 148)
  ..lineTo(210, 148);

canvas.drawPath(connections, connectionPaint);

// ---------------------------------------------------------------
// FEATURE CARDS
// ---------------------------------------------------------------

// Top row
_drawCategoryCard(
  canvas, 29, 38, 'Photos', Icons.photo,
);

_drawCategoryCard(
  canvas, 201, 38, 'Links', Icons.link,
);

// Middle row
_drawCategoryCard(
  canvas, 0, 83, 'Videos', Icons.play_arrow,
);

_drawCategoryCard(
  canvas, 105, 83, 'Collections', Icons.collections,
  width: 90,
);

_drawCategoryCard(
  canvas, 230, 83, 'Folders', Icons.folder,
);

// Bottom row
_drawCategoryCard(
  canvas, 20, 128, 'Notes', Icons.note_alt,
);

_drawCategoryCard(
  canvas, 210, 128, 'To-Do', Icons.check_circle,
);


    // Desk
    _shadow(
      canvas,
      const Rect.fromLTWH(33, 258, 232, 10),
      Colors.black.withAlpha(100),
      4,
    );

    _gradientRect(
      canvas,
      const Rect.fromLTWH(45, 190, 208, 10),
      4,
      const [_Palette.orangeLight, _Palette.orange],
    );

    _gradientRect(
      canvas,
      const Rect.fromLTWH(55, 198, 6, 66),
      2,
      const [_Palette.darkLight, _Palette.dark],
    );

    _gradientRect(
      canvas,
      const Rect.fromLTWH(235, 198, 6, 66),
      2,
      const [_Palette.darkLight, _Palette.dark],
    );

    // Laptop
    _gradientRect(
      canvas,
      const Rect.fromLTWH(100, 164, 48, 27),
      4,
      const [Color(0xFF555C65), Color(0xFF242A32)],
    );

    canvas.drawRect(
      const Rect.fromLTWH(104, 168, 40, 19),
      _paint(const Color(0xFFD7DADF)),
    );

    // Person
   canvas.save();
canvas.translate(115, 112);
canvas.scale(0.95);
_drawDetailedPerson(canvas, _Palette.dark);
canvas.restore();

    // Desk accessories
    _gradientRect(
      canvas,
      const Rect.fromLTWH(52, 206, 23, 49),
      4,
      const [_Palette.orangeLight, _Palette.orangeDark],
    );

    _drawPlant(canvas, const Offset(58, 159), scale: 0.45);
  }

  @override
  bool shouldRepaint(covariant _DiscoverPainter oldDelegate) => false;
}



// =====================================================================
// 2. ORGANIZE ILLUSTRATION
// =====================================================================

class OrganizeIllustration extends StatelessWidget {
  const OrganizeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: kIllustrationWidth,
      height: kIllustrationHeight,
      child: CustomPaint(
        painter: _OrganizePainter(),
      ),
    );
  }
}

class _OrganizePainter extends CustomPainter {
  const _OrganizePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // ---------------------------------------------------------------
    // BACKGROUND WINDOW
    // ---------------------------------------------------------------

    _drawWindow(canvas, 225, 10);

    // ---------------------------------------------------------------
    // FLOATING PEACH PANELS
    // ---------------------------------------------------------------

    _gradientRect(
      canvas,
      const Rect.fromLTWH(0, 40, 54, 35),
      5,
      const [_Palette.peachLight, _Palette.peach],
    );

    _gradientRect(
      canvas,
      const Rect.fromLTWH(0, 82, 54, 35),
      5,
      const [_Palette.peach, Color(0xFFFFC5A5)],
    );

    // ---------------------------------------------------------------
    // PHONE SHADOW
    // ---------------------------------------------------------------

    _shadow(
      canvas,
      const Rect.fromLTWH(48, 245, 147, 25),
      Colors.black.withAlpha(160),
      12,
    );

    // ---------------------------------------------------------------
    // PHONE OUTER BODY
    // ---------------------------------------------------------------

    _gradientRect(
      canvas,
      const Rect.fromLTWH(45, 7, 142, 252),
      23,
      const [
        Color(0xFF4B535F),
        Color(0xFF252C35),
        Color(0xFF11151B),
      ],
    );

    // ---------------------------------------------------------------
    // PHONE BORDER HIGHLIGHT
    // ---------------------------------------------------------------

    _roundRect(
      canvas,
      const Rect.fromLTWH(51, 13, 130, 240),
      19,
      _paint(
        const Color(0xFF69727E),
        style: PaintingStyle.stroke,
        strokeWidth: 1.5,
      ),
    );

    // ---------------------------------------------------------------
    // PHONE SCREEN
    // ---------------------------------------------------------------

    _gradientRect(
      canvas,
      const Rect.fromLTWH(59, 30, 114, 215),
      12,
      const [
        Color(0xFF292F39),
        Color(0xFF171B22),
      ],
    );

    // ---------------------------------------------------------------
    // FEATURE CARDS
    // ---------------------------------------------------------------

    final cardY = [
      43.0,
      85.0,
      127.0,
      169.0,
      211.0,
    ];

    final cardColors = [
      _Palette.orange,
      const Color(0xFFE84736),
      const Color(0xFF626B78),
      const Color(0xFF626B78),
      _Palette.orangeDark,
    ];

    final cardIcons = [
      Icons.description,
      Icons.picture_as_pdf,
      Icons.image,
      Icons.play_arrow,
      Icons.folder,
    ];

    final cardTitles = [
      'Notes',
      'Documents',
      'Photos',
      'Videos',
      'Folders',
    ];

    final cardSubtitles = [
      '12 notes saved',
      '8 PDF files',
      '24 photos',
      '5 videos',
      '3 folders',
    ];

    for (int i = 0; i < cardY.length; i++) {
      final y = cardY[i];

      // Card shadow
      _shadow(
        canvas,
        Rect.fromLTWH(66, y + 2, 99, 34),
        Colors.black.withAlpha(70),
        3,
      );

      // Peach card background
      _gradientRect(
        canvas,
        Rect.fromLTWH(66, y, 99, 34),
        7,
        const [
          Color(0xFFFFEBDD),
          Color(0xFFFFD5BB),
        ],
      );

      // Colored icon background
      _roundRect(
        canvas,
        Rect.fromLTWH(73, y + 6, 23, 22),
        5,
        _paint(cardColors[i]),
      );

      // Feature icon
      final iconPainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(
            cardIcons[i].codePoint,
          ),
          style: TextStyle(
            fontFamily: cardIcons[i].fontFamily,
            package: cardIcons[i].fontPackage,
            fontSize: 14,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      iconPainter.layout();

      iconPainter.paint(
        canvas,
        Offset(
          84.5 - iconPainter.width / 2,
          y + 17 - iconPainter.height / 2,
        ),
      );

      // Feature title - BLACK
      final titlePainter = TextPainter(
        text: TextSpan(
          text: cardTitles[i],
          style: const TextStyle(
            color: Color(0xFF252525),
            fontSize: 7,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '...',
      );

      titlePainter.layout(maxWidth: 61);

      titlePainter.paint(
        canvas,
        Offset(101, y + 8),
      );

      // Feature subtitle - DARK GRAY
      final subtitlePainter = TextPainter(
        text: TextSpan(
          text: cardSubtitles[i],
          style: const TextStyle(
            color: Color(0xFF555555),
            fontSize: 6,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '...',
      );

      subtitlePainter.layout(maxWidth: 61);

      subtitlePainter.paint(
        canvas,
        Offset(101, y + 19),
      );
    }

    // ---------------------------------------------------------------
    // PLANT
    // ---------------------------------------------------------------

    _drawPlant(
      canvas,
      const Offset(0, 190),
      scale: 0.85,
    );

    // ---------------------------------------------------------------
    // STOOL
    // ---------------------------------------------------------------

    _gradientRect(
      canvas,
      const Rect.fromLTWH(222, 191, 54, 8),
      4,
      const [
        _Palette.orangeLight,
        _Palette.orange,
      ],
    );

    // Stool left leg
    _line(
      canvas,
      const Offset(231, 198),
      const Offset(231, 270),
      Colors.white,
      3,
    );

    // Stool right leg
    _line(
      canvas,
      const Offset(267, 198),
      const Offset(267, 270),
      Colors.white,
      3,
    );

    // Stool bottom
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(249, 270),
        width: 42,
        height: 10,
      ),
      _paint(
        Colors.white.withAlpha(180),
        style: PaintingStyle.stroke,
        strokeWidth: 2,
      ),
    );

    // ---------------------------------------------------------------
    // PERSON SHADOW
    // ---------------------------------------------------------------

    _shadow(
      canvas,
      const Rect.fromLTWH(199, 245, 76, 15),
      Colors.black.withAlpha(120),
      5,
    );

    // ---------------------------------------------------------------
    // PERSON
    // ---------------------------------------------------------------

    canvas.save();

    canvas.translate(200, 88);
    canvas.scale(0.85);

    _drawDetailedPerson(
      canvas,
      const Color(0xFFFF7819),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _OrganizePainter oldDelegate,
  ) => false;
}


// =====================================================================
// 3. SAFE ILLUSTRATION
// =====================================================================

class SafeIllustration extends StatelessWidget {
  const SafeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: kIllustrationWidth,
      height: kIllustrationHeight,
      child: CustomPaint(
        painter: _SafePainter(),
      ),
    );
  }
}

class _SafePainter extends CustomPainter {
  const _SafePainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawWindow(canvas, 226, 10);

    // Device shadow
    _shadow(
      canvas,
      const Rect.fromLTWH(15, 244, 151, 25),
      Colors.black.withAlpha(140),
      12,
    );

    // Device outer body
    _gradientRect(
      canvas,
      const Rect.fromLTWH(15, 14, 143, 247),
      24,
      const [
        Color(0xFF4B535E),
        Color(0xFF252C35),
        Color(0xFF11151B),
      ],
    );

    // Side highlight
    _roundRect(
      canvas,
      const Rect.fromLTWH(22, 21, 129, 232),
      18,
      _paint(
        const Color(0xFF65707C),
        style: PaintingStyle.stroke,
        strokeWidth: 1.5,
      ),
    );

    // Device screen
    _gradientRect(
      canvas,
      const Rect.fromLTWH(30, 33, 113, 207),
      14,
      const [Color(0xFF343B46), Color(0xFF1C222B)],
    );

    // Cloud
    _shadow(
      canvas,
      const Rect.fromLTWH(43, 111, 91, 45),
      Colors.black.withAlpha(120),
      5,
    );

    canvas.drawCircle(
      const Offset(72, 116),
      22,
      _paint(const Color(0xFFFF7819)),
    );

    canvas.drawCircle(
      const Offset(99, 108),
      27,
      _paint(const Color(0xFFFF8B24)),
    );

    canvas.drawCircle(
      const Offset(119, 124),
      19,
      _paint(const Color(0xFFFF7417)),
    );

    _gradientRect(
      canvas,
      const Rect.fromLTWH(54, 120, 70, 26),
      13,
      const [_Palette.orangeLight, _Palette.orange],
    );

    // Upload arrow
    final arrow = Path()
      ..moveTo(88, 101)
      ..lineTo(75, 116)
      ..lineTo(83, 116)
      ..lineTo(83, 133)
      ..lineTo(94, 133)
      ..lineTo(94, 116)
      ..lineTo(102, 116)
      ..close();

    canvas.drawPath(arrow, _paint(Colors.white));

    // Sync symbol
    canvas.drawArc(
      const Rect.fromLTWH(55, 157, 47, 43),
      0.3,
      2.5,
      false,
      _paint(Colors.white, style: PaintingStyle.stroke, strokeWidth: 4),
    );

    canvas.drawArc(
      const Rect.fromLTWH(55, 157, 47, 43),
      math.pi + 0.3,
      2.5,
      false,
      _paint(Colors.white, style: PaintingStyle.stroke, strokeWidth: 4),
    );

    // Small warning/notification panel
    _roundRect(
      canvas,
      const Rect.fromLTWH(37, 205, 99, 26),
      6,
      _paint(const Color(0xFF414A57)),
    );

    _roundRect(
      canvas,
      const Rect.fromLTWH(43, 210, 18, 17),
      4,
      _paint(_Palette.orange),
    );

    _textLine(canvas, const Offset(68, 211), 48);
    _textLine(canvas, const Offset(68, 220), 34);

    // Shield badge
    final shield = Path()
      ..moveTo(122, 25)
      ..lineTo(145, 33)
      ..lineTo(143, 55)
      ..quadraticBezierTo(138, 69, 123, 77)
      ..quadraticBezierTo(108, 69, 105, 55)
      ..lineTo(103, 33)
      ..close();

    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          colors: [_Palette.orangeLight, _Palette.orangeDark],
        ).createShader(const Rect.fromLTWH(103, 25, 42, 52)),
    );

    canvas.drawPath(
      Path()
        ..moveTo(115, 49)
        ..lineTo(121, 55)
        ..lineTo(133, 40),
      _paint(Colors.white, style: PaintingStyle.stroke, strokeWidth: 4),
    );

    // Orange beanbag
    _shadow(
      canvas,
      const Rect.fromLTWH(134, 251, 157, 20),
      Colors.black.withAlpha(130),
      8,
    );

    canvas.drawOval(
      const Rect.fromLTWH(137, 157, 157, 112),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: [
            Color(0xFFFFA044),
            Color(0xFFFF7919),
            Color(0xFFE9560B),
          ],
        ).createShader(const Rect.fromLTWH(137, 157, 157, 112)),
    );

    // Person sitting on beanbag
    canvas.save();
    canvas.translate(174, 83);
    canvas.scale(0.92);
    _drawDetailedPerson(canvas, const Color(0xFFFFE0CB));
    canvas.restore();

    // Laptop
    _gradientRect(
      canvas,
      const Rect.fromLTWH(177, 139, 52, 30),
      3,
      const [Color(0xFFDDE0E4), Color(0xFF9EA6AF)],
    );

    canvas.drawRect(
      const Rect.fromLTWH(182, 143, 42, 21),
      _paint(const Color(0xFFCBD1D8)),
    );

    _line(
      canvas,
      const Offset(173, 169),
      const Offset(235, 169),
      const Color(0xFF7D8791),
      3,
    );

    // Plant
    _drawPlant(canvas, const Offset(0, 168), scale: 0.75);
  }

  @override
  bool shouldRepaint(covariant _SafePainter oldDelegate) => false;
}

// ---------------------------------------------------------------------
// Detailed seated person used by the second and third illustrations.

void _drawDetailedPerson(Canvas canvas, Color shirt) {
  // Hair behind head
  canvas.drawOval(
    const Rect.fromLTWH(29, 2, 37, 42),
    _paint(const Color(0xFF171719)),
  );

  // Back hair
  canvas.drawOval(
    const Rect.fromLTWH(24, 17, 15, 30),
    _paint(const Color(0xFF171719)),
  );

  // Neck
  _roundRect(
    canvas,
    const Rect.fromLTWH(40, 34, 13, 15),
    4,
    _paint(_Palette.skin),
  );

  // Face
  canvas.drawOval(
    const Rect.fromLTWH(32, 8, 31, 34),
    _paint(_Palette.skinLight),
  );

  // Hair fringe
  final fringe = Path()
    ..moveTo(30, 25)
    ..quadraticBezierTo(24, 4, 46, 3)
    ..quadraticBezierTo(67, 3, 64, 25)
    ..quadraticBezierTo(55, 15, 47, 17)
    ..quadraticBezierTo(38, 24, 30, 25)
    ..close();

  canvas.drawPath(fringe, _paint(const Color(0xFF171719)));

  // Eyes
  canvas.drawCircle(
    const Offset(42, 27),
    1.6,
    _paint(const Color(0xFF28201D)),
  );

  canvas.drawCircle(
    const Offset(54, 27),
    1.6,
    _paint(const Color(0xFF28201D)),
  );

  // Nose
  canvas.drawCircle(
    const Offset(49, 32),
    1.3,
    _paint(const Color(0xFF80513D)),
  );

  // Smile
  canvas.drawArc(
    const Rect.fromLTWH(44, 32, 10, 7),
    0.2,
    2.5,
    false,
    _paint(
      const Color(0xFF653D30),
      style: PaintingStyle.stroke,
      strokeWidth: 1.2,
    ),
  );

  // Torso
  final torso = Path()
    ..moveTo(39, 43)
    ..quadraticBezierTo(32, 42, 27, 52)
    ..lineTo(22, 77)
    ..quadraticBezierTo(21, 88, 33, 91)
    ..lineTo(67, 91)
    ..quadraticBezierTo(77, 88, 73, 77)
    ..lineTo(66, 52)
    ..quadraticBezierTo(61, 42, 54, 43)
    ..close();

  canvas.drawPath(
    torso,
    Paint()
      ..shader = LinearGradient(
        colors: [
          shirt,
          Color.lerp(shirt, Colors.black, 0.18)!,
        ],
      ).createShader(const Rect.fromLTWH(22, 43, 55, 48)),
  );

  // White inner shirt
  _roundRect(
    canvas,
    const Rect.fromLTWH(42, 47, 15, 36),
    6,
    _paint(Colors.white),
  );

  // Left arm
  final leftArm = Path()
    ..moveTo(30, 50)
    ..quadraticBezierTo(23, 57, 16, 66)
    ..quadraticBezierTo(10, 72, 5, 76);

  canvas.drawPath(
    leftArm,
    _paint(shirt, style: PaintingStyle.stroke, strokeWidth: 12),
  );

  canvas.drawCircle(
    const Offset(5, 76),
    6,
    _paint(_Palette.skinLight),
  );

  // Right arm
  final rightArm = Path()
    ..moveTo(65, 50)
    ..quadraticBezierTo(72, 57, 77, 68)
    ..quadraticBezierTo(81, 73, 84, 76);

  canvas.drawPath(
    rightArm,
    _paint(shirt, style: PaintingStyle.stroke, strokeWidth: 12),
  );

  canvas.drawCircle(
    const Offset(84, 76),
    6,
    _paint(_Palette.skinLight),
  );

  // Seated upper legs
  _gradientRect(
    canvas,
    const Rect.fromLTWH(29, 83, 47, 19),
    8,
    const [
      Color(0xFF343B46),
      Color(0xFF1A2028),
    ],
  );

  // Left bent leg
  final leftLeg = Path()
    ..moveTo(38, 96)
    ..quadraticBezierTo(29, 109, 23, 122);

  canvas.drawPath(
    leftLeg,
    _paint(
      const Color(0xFF252B34),
      style: PaintingStyle.stroke,
      strokeWidth: 13,
    ),
  );

  // Right bent leg
  final rightLeg = Path()
    ..moveTo(64, 96)
    ..quadraticBezierTo(76, 105, 84, 119);

  canvas.drawPath(
    rightLeg,
    _paint(
      const Color(0xFF252B34),
      style: PaintingStyle.stroke,
      strokeWidth: 13,
    ),
  );

  // Left shoe
  _roundRect(
    canvas,
    const Rect.fromLTWH(9, 117, 29, 11),
    6,
    _paint(Colors.white),
  );

  // Right shoe
  _roundRect(
    canvas,
    const Rect.fromLTWH(76, 115, 29, 11),
    6,
    _paint(Colors.white),
  );

  // Shoe details
  _line(
    canvas,
    const Offset(16, 120),
    const Offset(30, 120),
    const Color(0xFFCFD1D5),
    1,
  );

  _line(
    canvas,
    const Offset(83, 119),
    const Offset(98, 119),
    const Color(0xFFCFD1D5),
    1,
  );
}
  