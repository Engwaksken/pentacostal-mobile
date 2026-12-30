import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Light Pentecost graphics behind every screen: the dove of the Holy Spirit, tongues of fire, and small flames,
/// or the picture an administrator uploaded for the app ([BackgroundPicture]).
/// The same picture as the website's (assets/img/bg-*.svg there).
class PageBackground extends StatelessWidget {
  const PageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final picture = theme.extension<BackgroundPicture>();
    final graphics = CustomPaint(painter: _BackgroundPainter(scheme.primary, scheme.secondary), size: Size.infinite);
    return Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: RepaintBoundary(child: picture?.image == null ? graphics : _uploaded(picture!, graphics))),
          child,
        ],
      );
  }
}

/// The uploaded picture under a veil of the background colour. A picture that cannot be opened gives [fallback].
Widget _uploaded(BackgroundPicture picture, Widget fallback) => Image(
  image: picture.image!,
  fit: BoxFit.cover,
  width: double.infinity,
  height: double.infinity,
  gaplessPlayback: true,
  excludeFromSemantics: true,
  errorBuilder: (context, error, stackTrace) => fallback,
  frameBuilder: (context, child, frame, loadedAtOnce) => ColoredBox(
    color: AppColors.background,
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(color: AppColors.background.withValues(alpha: picture.fade)),
      child: child,
    ),
  ),
);

/// The administrator's background picture, carried by the theme so every page changes with it.
@immutable
class BackgroundPicture extends ThemeExtension<BackgroundPicture> {
  const BackgroundPicture(this.image, this.fade);

  final ImageProvider? image;
  final double fade;

  @override
  BackgroundPicture copyWith({ImageProvider? image, double? fade}) => BackgroundPicture(image ?? this.image, fade ?? this.fade);

  @override
  BackgroundPicture lerp(BackgroundPicture? other, double t) => other == null || t < .5 ? this : other;

  @override
  bool operator ==(Object other) => other is BackgroundPicture && other.image == image && other.fade == fade;

  @override
  int get hashCode => Object.hash(image, fade);
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter(this.primary, this.secondary);

  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.background);
    _flames(canvas, size);
    _dove(canvas, size);
    _fire(canvas, size);
  }

  void _flames(Canvas canvas, Size size) {
    final paint = Paint()..color = primary.withValues(alpha: .07);
    for (var y = 0.0; y < size.height; y += 180) {
      for (var x = 0.0; x < size.width; x += 180) {
        _draw(canvas, _flame, paint, x + 30, y + 22, .26);
        _draw(canvas, _flame, paint, x + 120, y + 112, .26);
        canvas.drawCircle(Offset(x + 134, y + 44), 4, paint);
        canvas.drawCircle(Offset(x + 44, y + 134), 4, paint);
      }
    }
  }

  /// The dove flying down in a glow with beams of light, on a 640 x 640 board in the top right corner.
  void _dove(Canvas canvas, Size size) {
    final board = math.min(520.0, size.width * .95);
    const centre = Offset(400, 230);
    final glow = Rect.fromCircle(center: centre, radius: 300);
    final beams = Path();
    for (var i = 0; i < 16; i++) {
      final angle = (i * 22.5 + 11.25) * math.pi / 180;
      const half = 2.6 * math.pi / 180;
      final length = i.isEven ? 300.0 : 235.0;
      beams.addPolygon([
        centre + Offset.fromDirection(angle - half / 2, 165),
        centre + Offset.fromDirection(angle - half, length),
        centre + Offset.fromDirection(angle + half, length),
        centre + Offset.fromDirection(angle + half / 2, 165),
      ], true);
    }
    Shader fade(double alpha, double from) => RadialGradient(
      colors: [secondary.withValues(alpha: alpha), secondary.withValues(alpha: 0)],
      stops: [from, 1],
    ).createShader(glow);
    canvas
      ..save()
      ..translate(size.width - board, 0)
      ..scale(board / 640)
      ..drawCircle(centre, 300, Paint()..shader = fade(.42, 0))
      ..drawPath(beams, Paint()..shader = fade(.34, .5))
      ..translate(centre.dx, centre.dy)
      ..rotate(24 * math.pi / 180)
      ..scale(.72)
      ..translate(-200, -140)
      ..drawPath(_doveShape, Paint()..color = Colors.white.withValues(alpha: .9))
      ..restore();
  }

  /// Two rows of flames along the bottom.
  void _fire(Canvas canvas, Size size) {
    // Drawn on a 1600 x 340 board, at least 1100 wide so the flames keep their size on phones.
    final scale = math.max(size.width, 1100) / 1600;
    canvas
      ..save()
      ..translate((size.width - 1600 * scale) / 2, size.height - 340 * scale)
      ..scale(scale);
    Paint tint(Color color, double white) => Paint()..color = Color.lerp(color, Colors.white, white)!;
    void row(List<(double, double)> flames, double base, Paint outer, Paint inner) {
      for (final (x, s) in flames) {
        _draw(canvas, _flame, outer, x, base - 160 * s, s);
      }
      for (final (x, s) in flames) {
        _draw(canvas, _flameHeart, inner, x, base - 160 * s, s);
      }
    }

    row(_backFlames, 300, tint(primary, .81), tint(secondary, .62));
    canvas.drawPath(_backGround, tint(primary, .78));
    row(_frontFlames, 338, tint(primary, .73), tint(secondary, .5));
    canvas
      ..drawPath(_frontGround, tint(primary, .7))
      ..restore();
  }

  static void _draw(Canvas canvas, Path path, Paint paint, double x, double y, double scale) {
    canvas
      ..save()
      ..translate(x, y)
      ..scale(scale)
      ..drawPath(path, paint)
      ..restore();
  }

  // Each flame: left edge and scale.
  static const _backFlames = [(40.0, 1.35), (210.0, 1.0), (350.0, 1.55), (540.0, 1.1), (690.0, 1.7), (890.0, 1.15), (1040.0, 1.5), (1230.0, 1.05), (1370.0, 1.6), (1540.0, 1.1)];
  static const _frontFlames = [(-30.0, 1.0), (130.0, 1.25), (290.0, .85), (450.0, 1.2), (620.0, .9), (790.0, 1.3), (975.0, .9), (1140.0, 1.2), (1310.0, .9), (1460.0, 1.2)];

  // The same outlines as in the website's SVG files.
  static final _flame = _shape('M50 0C58 38 96 62 96 104C96 138 76 160 50 160C24 160 4 138 4 104C4 84 14 70 24 56C28 70 34 76 40 78C36 50 40 22 50 0Z');
  static final _flameHeart = _shape('M52 78C56 96 72 108 72 128C72 146 62 156 50 156C38 156 28 146 28 130C28 114 44 102 52 78Z');
  static final _doveShape = _shape(
    'M200 268C188 250 176 236 178 214C174 196 160 188 138 180C60 150 12 80 8 14C26 30 48 36 66 32C74 48 92 60 110 5'
    '6C116 74 132 84 148 80C154 98 168 112 182 120C178 90 168 60 156 30C170 38 186 36 200 24C214 36 230 38 244 30C2'
    '32 60 222 90 218 120C232 112 246 98 252 80C268 84 284 74 290 56C308 60 326 48 334 32C352 36 374 30 392 14C388 '
    '80 340 150 262 180C240 188 226 196 222 214C224 236 212 250 200 268Z',
  );
  static final _backGround = _shape('M0 262C200 222 400 222 640 256C880 290 1100 292 1300 256C1420 234 1520 230 1600 244L1600 340L0 340Z');
  static final _frontGround = _shape('M0 318C260 292 520 300 800 316C1080 332 1340 318 1600 298L1600 340L0 340Z');

  /// A path from SVG path data that uses only the absolute commands M, L, C and Z.
  static Path _shape(String data) {
    final path = Path();
    for (final command in RegExp(r'([MLCZ])([^MLCZ]*)').allMatches(data)) {
      final n = [for (final m in RegExp(r'-?[\d.]+').allMatches(command[2]!)) double.parse(m[0]!)];
      switch (command[1]) {
        case 'M':
          path.moveTo(n[0], n[1]);
        case 'L':
          path.lineTo(n[0], n[1]);
        case 'C':
          path.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
        case 'Z':
          path.close();
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

/// The platform's usual page change, with [PageBackground] behind every page.
class BackgroundPageTransitions extends PageTransitionsBuilder {
  const BackgroundPageTransitions(this.inner);

  final PageTransitionsBuilder inner;

  static final theme = PageTransitionsTheme(
    builders: {for (final MapEntry(:key, :value) in const PageTransitionsTheme().builders.entries) key: BackgroundPageTransitions(value)},
  );

  @override
  Duration get transitionDuration => inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition => inner.delegatedTransition;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      inner.buildTransitions(route, context, animation, secondaryAnimation, PageBackground(child: child));
}
