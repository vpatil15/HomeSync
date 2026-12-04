import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The splash background. The phone's own launch screen uses the same color
/// (LaunchScreen.storyboard on iPhone, launch_background.xml on Android), so
/// the app opens without a flash.
const splashTop = Color(0xFF00796B);
const splashBottom = Color(0xFF004D40);

/// The animated opening screen.
///
/// It tells the idea of the app in under three seconds:
/// 1. A house draws itself.
/// 2. The door opens up and the windows light up: people are home.
/// 3. Sync arrows circle the house, carrying three roommates with them.
/// 4. "HomeSync" rises letter by letter, then the tagline appears.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  /// Called when the animation is over.
  final VoidCallback onFinished;

  static const duration = Duration(milliseconds: 3000);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: SplashScreen.duration);

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    // People who turned off animations on their phone skip straight ahead.
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onFinished());
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The part of the animation between [begin] and [end] (0 to 1), eased.
  double _phase(double begin, double end, [Curve curve = Curves.easeInOut]) {
    final t = ((_controller.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status bar icons on the teal background.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [splashTop, splashBottom],
            ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final outline = _phase(0.0, 0.32, Curves.easeInOutCubic);
              final door = _phase(0.28, 0.42, Curves.easeOutBack);
              final windows = [
                _phase(0.36, 0.46),
                _phase(0.42, 0.52),
              ];
              final ring = _phase(0.40, 0.75, Curves.easeOutCubic);
              final people = _phase(0.48, 0.72, Curves.elasticOut);
              // The arrows keep turning gently until the end.
              final spin = _phase(0.40, 1.0, Curves.easeOutCubic);
              final tagline = _phase(0.78, 0.95);
              final glow = _phase(0.5, 0.8);

              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 220,
                      child: CustomPaint(
                        painter: _HousePainter(
                          outline: outline,
                          door: door,
                          windows: windows,
                          ring: ring,
                          people: people,
                          spin: spin,
                          glow: glow,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    _Wordmark(controller: _controller),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: tagline,
                      child: Transform.translate(
                        offset: Offset(0, 8 * (1 - tagline)),
                        child: Text(
                          'Your home, in sync.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 16,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// "HomeSync": each letter rises and fades in a little after the one before.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.controller});

  final AnimationController controller;

  static const _word = 'HomeSync';
  static const _mint = Color(0xFF80CBC4);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _word.length; i++)
          Builder(builder: (context) {
            const start = 0.55, step = 0.03, length = 0.14;
            final begin = start + i * step;
            final raw = ((controller.value - begin) / length).clamp(0.0, 1.0);
            final t = Curves.easeOutBack.transform(raw);
            return Opacity(
              opacity: raw,
              child: Transform.translate(
                offset: Offset(0, 24 * (1 - t)),
                child: Text(
                  _word[i],
                  style: TextStyle(
                    // "Home" in white, "Sync" in mint.
                    color: i < 4 ? Colors.white : _mint,
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _HousePainter extends CustomPainter {
  _HousePainter({
    required this.outline,
    required this.door,
    required this.windows,
    required this.ring,
    required this.people,
    required this.spin,
    required this.glow,
  });

  final double outline;
  final double door;
  final List<double> windows;
  final double ring;
  final double people;
  final double spin;
  final double glow;

  static const _warm = Color(0xFFFFD54F);
  static const _roommates = [
    Color(0xFFFF8A65),
    Color(0xFF81D4FA),
    Color(0xFFCE93D8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 200 x 200 grid, scaled to fit.
    final scale = size.width / 200;
    canvas.save();
    canvas.scale(scale);
    const center = Offset(100, 106);

    _paintGlow(canvas, center);
    _paintHouse(canvas);
    _paintRing(canvas, center);

    canvas.restore();
  }

  /// A soft light behind the house once everyone is home.
  void _paintGlow(Canvas canvas, Offset center) {
    if (glow == 0) return;
    canvas.drawCircle(
      center,
      70,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.10 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );
  }

  void _paintHouse(Canvas canvas) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Roof (with chimney), then walls, drawn as one continuous line.
    final house = Path()
      ..moveTo(38, 98)
      ..lineTo(100, 44)
      ..lineTo(122, 63)
      ..lineTo(122, 48)
      ..lineTo(136, 48)
      ..lineTo(136, 75)
      ..lineTo(162, 98)
      ..moveTo(56, 84)
      ..lineTo(56, 160)
      ..lineTo(144, 160)
      ..lineTo(144, 84);

    // The walls fill in softly once the outline is nearly done.
    final fill = Path()
      ..moveTo(56, 84)
      ..lineTo(100, 46)
      ..lineTo(144, 84)
      ..lineTo(144, 160)
      ..lineTo(56, 160)
      ..close();
    final fillAmount = ((outline - 0.6) / 0.4).clamp(0.0, 1.0);
    canvas.drawPath(fill,
        Paint()..color = Colors.white.withValues(alpha: 0.12 * fillAmount));

    canvas.drawPath(_partOf(house, outline), stroke);

    // The door rises from the ground.
    if (door > 0) {
      const doorWidth = 26.0, doorHeight = 40.0;
      final height = doorHeight * door;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(100 - doorWidth / 2, 160 - height, doorWidth, height),
          topLeft: const Radius.circular(13),
          topRight: const Radius.circular(13),
        ),
        Paint()..color = Colors.white,
      );
      // Door knob.
      if (door > 0.8) {
        canvas.drawCircle(const Offset(106, 142), 2.2,
            Paint()..color = splashBottom.withValues(alpha: door));
      }
    }

    // The windows light up, one after the other.
    const windowRects = [
      Rect.fromLTWH(66, 100, 20, 20),
      Rect.fromLTWH(114, 100, 20, 20),
    ];
    for (var i = 0; i < windowRects.length; i++) {
      final t = windows[i];
      if (t == 0) continue;
      final rect =
          RRect.fromRectAndRadius(windowRects[i], const Radius.circular(4));
      canvas.drawRRect(
        rect.inflate(6 * t),
        Paint()
          ..color = _warm.withValues(alpha: 0.45 * t)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawRRect(
          rect, Paint()..color = Color.lerp(Colors.white, _warm, t)!);
      // Window panes.
      final pane = Paint()
        ..color = splashBottom.withValues(alpha: 0.5 * t)
        ..strokeWidth = 1.5;
      final c = windowRects[i].center;
      canvas.drawLine(Offset(c.dx, windowRects[i].top),
          Offset(c.dx, windowRects[i].bottom), pane);
      canvas.drawLine(Offset(windowRects[i].left, c.dy),
          Offset(windowRects[i].right, c.dy), pane);
    }
  }

  /// Three arrows chasing each other around the house, each pushed along by
  /// a roommate: everyone in sync.
  void _paintRing(Canvas canvas, Offset center) {
    if (ring == 0) return;
    const radius = 92.0;
    final rotation = -math.pi / 2 + spin * math.pi * 1.25;
    final sweep = math.pi * 0.42 * ring;
    final arc = Paint()
      ..color = const Color(0xFF80CBC4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (final offset in [0.0, 2 * math.pi / 3, 4 * math.pi / 3]) {
      final start = rotation + offset;
      canvas.drawArc(rect, start, sweep, false, arc);

      // Arrowhead at the end of each arc.
      final end = start + sweep;
      final tip = center + Offset(math.cos(end), math.sin(end)) * radius;
      final along = Offset(-math.sin(end), math.cos(end));
      final out = Offset(math.cos(end), math.sin(end));
      final size = 10 * ring;
      final head = Path()
        ..moveTo(tip.dx + along.dx * size, tip.dy + along.dy * size)
        ..lineTo(tip.dx + out.dx * size * 0.8, tip.dy + out.dy * size * 0.8)
        ..lineTo(tip.dx - out.dx * size * 0.8, tip.dy - out.dy * size * 0.8)
        ..close();
      canvas.drawPath(head, Paint()..color = const Color(0xFF80CBC4));
    }

    // A roommate at the tail of each arrow.
    if (people == 0) return;
    for (var i = 0; i < _roommates.length; i++) {
      final angle = rotation + i * (2 * math.pi / 3);
      final position =
          center + Offset(math.cos(angle), math.sin(angle)) * radius;
      final r = 9 * people;
      canvas.drawCircle(position, r + 3, Paint()..color = splashBottom);
      canvas.drawCircle(position, r, Paint()..color = _roommates[i]);
      // A little head and shoulders.
      final face = Paint()..color = Colors.white.withValues(alpha: 0.9);
      canvas.drawCircle(
          position + Offset(0, -2.5 * people), 2.8 * people, face);
      canvas.drawArc(
        Rect.fromCenter(
            center: position + Offset(0, 5 * people),
            width: 10 * people,
            height: 8 * people),
        math.pi,
        math.pi,
        true,
        face,
      );
    }
  }

  /// The first [fraction] of [path], so it looks like it is being drawn.
  static Path _partOf(Path path, double fraction) {
    final result = Path();
    if (fraction <= 0) return result;
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
    var remaining = total * fraction;
    for (final metric in metrics) {
      if (remaining <= 0) break;
      final length = math.min(remaining, metric.length);
      result.addPath(metric.extractPath(0, length), Offset.zero);
      remaining -= length;
    }
    return result;
  }

  @override
  bool shouldRepaint(_HousePainter old) =>
      old.outline != outline ||
      old.door != door ||
      old.windows[0] != windows[0] ||
      old.windows[1] != windows[1] ||
      old.ring != ring ||
      old.people != people ||
      old.spin != spin ||
      old.glow != glow;
}
