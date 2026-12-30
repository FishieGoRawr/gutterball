import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../src/palette.dart';
import '../src/sim.dart';

/// Draws the alley and the playfield in a fixed 360x640 virtual canvas.
///
/// The alley is drawn procedurally for now. It is isolated in
/// [_paintAlley] so a baked PNG background can replace it in one place.
class GutterballGame extends FlameGame {
  GutterballGame({int seed = 7}) : _sim = GutterballSim(seed: seed);

  final GutterballSim _sim;
  GutterballSim get sim => _sim;

  static const double vw = 360;
  static const double vh = 640;
  static const double horizonY = 340;
  static const double laneHalfAtPin = 120;
  static const double pinU = 0.94;

  List<Offset> _confetti = const [];

  @override
  Future<void> onLoad() async {
    _confetti = _buildConfetti();
    await super.onLoad();
  }

  List<Offset> _buildConfetti() {
    final rnd = math.Random(11);
    final out = <Offset>[];
    for (var i = 0; i < 240; i++) {
      out.add(Offset(
        rnd.nextDouble() * vw,
        horizonY + rnd.nextDouble() * (vh - horizonY),
      ));
    }
    return out;
  }

  /// Maps a pointer in widget space to a lane position.
  void pointerToLane(Offset local, Size widgetSize) {
    final fit = math.min(widgetSize.width / vw, widgetSize.height / vh);
    if (fit <= 0) return;
    final offX = (widgetSize.width - vw * fit) / 2;
    if (_sim.gameOver) {
      _sim.reset();
      return;
    }
    final vx = (local.dx - offX) / fit;
    _sim.setTarget((vx - vw / 2) / laneHalfAtPin);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _sim.update(dt);
  }

  Offset _laneToScreen(double x, double u) {
    final y = horizonY + (vh - horizonY) * u;
    return Offset(vw / 2 + x * laneHalfAtPin * u, y);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final s = size;
    final fit = math.min(s.x / vw, s.y / vh);
    if (fit <= 0) return;
    final offX = (s.x - vw * fit) / 2;
    final offY = (s.y - vh * fit) / 2;

    canvas.save();
    canvas.translate(offX, offY);
    canvas.scale(fit);

    _paintAlley(canvas);
    _paintBalls(canvas);
    _paintShots(canvas);
    _paintPin(canvas);
    _paintHud(canvas);

    canvas.restore();
  }

  // ---------------------------------------------------------------- alley

  void _paintAlley(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, vw, vh), Paint()..color = Palette.bg);
    canvas.drawRect(const Rect.fromLTWH(0, 0, vw, 210), Paint()..color = Palette.ceiling);

    // far wall
    canvas.drawRect(
      const Rect.fromLTWH(0, 210, vw, horizonY - 210),
      Paint()..color = Palette.farWall,
    );
    final brickLine = Paint()..color = const Color(0xFF101018);
    for (double y = 210; y < horizonY; y += 11) {
      canvas.drawRect(Rect.fromLTWH(0, y, vw, 1.4), brickLine);
    }

    // CRT scorer bank
    for (var i = 0; i < 4; i++) {
      final x = vw / 2 - 96 + i * 52;
      canvas.drawRect(
        Rect.fromLTWH(x, 222, 40, 26),
        Paint()..color = const Color(0xFF161A24),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 4, 226, 32, 18),
        Paint()..color = Palette.crtDark,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 7, 230, 12, 2),
        Paint()..color = Palette.crt,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 7, 236, 18, 2),
        Paint()..color = Palette.crt,
      );
    }

    // FOR LEASE
    final sign = RRect.fromRectAndRadius(
      const Rect.fromLTWH(vw / 2 - 62, 258, 124, 32),
      const Radius.circular(2),
    );
    canvas.drawRRect(sign, Paint()..color = const Color(0xFF16161E));
    canvas.drawRRect(
      sign,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF5A5A70),
    );
    _text(
      canvas,
      'FOR LEASE',
      const Offset(vw / 2, 262),
      const TextStyle(
        color: Color(0xFFF0E0A8),
        fontSize: 14,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
      ),
      center: true,
    );
    _text(
      canvas,
      'FORMERLY LANE 7 BOWL',
      const Offset(vw / 2, 279),
      const TextStyle(
        color: Color(0xFFD0623A),
        fontSize: 7,
        letterSpacing: 0.8,
      ),
      center: true,
    );

    // carpet
    canvas.drawRect(
      const Rect.fromLTWH(0, horizonY, vw, vh - horizonY),
      Paint()..color = Palette.carpet,
    );
    for (var i = 0; i < _confetti.length; i++) {
      final p = _confetti[i];
      canvas.drawRect(
        Rect.fromLTWH(p.dx, p.dy, 2.4, 2.4),
        Paint()..color = Palette.confetti[i % Palette.confetti.length],
      );
    }

    _paintSeating(canvas);

    // gutters
    final gutters = Path()
      ..moveTo(vw / 2 - laneHalfAtPin - 14, vh)
      ..lineTo(vw / 2 + laneHalfAtPin + 14, vh)
      ..lineTo(vw / 2, horizonY)
      ..close();
    canvas.drawPath(gutters, Paint()..color = Palette.gutter);

    // lane
    final lane = Path()
      ..moveTo(vw / 2 - laneHalfAtPin, vh)
      ..lineTo(vw / 2 + laneHalfAtPin, vh)
      ..lineTo(vw / 2, horizonY)
      ..close();
    canvas.drawPath(lane, Paint()..color = Palette.wood);

    canvas.save();
    canvas.clipPath(lane);
    final plank = Paint()
      ..color = const Color(0x553A2410)
      ..strokeWidth = 1;
    for (var i = -7; i <= 7; i++) {
      final t = i / 7.0;
      canvas.drawLine(
        const Offset(vw / 2, horizonY),
        Offset(vw / 2 + t * laneHalfAtPin, vh),
        plank,
      );
    }
    final pool = Rect.fromLTWH(vw / 2 - 150, 430, 300, 260);
    canvas.drawRect(
      pool,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x66FFD080), Color(0x00FFD080)],
        ).createShader(pool),
    );
    canvas.restore();

    // haze over the far end of the lane
    final haze = Rect.fromLTWH(0, horizonY, vw, 170);
    canvas.drawRect(
      haze,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xEE05060C), Color(0x0005060C)],
        ).createShader(haze),
    );
  }

  /// A couple of dead tables and chairs on the carpet either side.
  void _paintSeating(Canvas canvas) {
    const seats = <List<double>>[
      [-0.72, 0.62, 1],
      [-0.62, 0.44, 1],
      [0.70, 0.56, 1],
      [0.60, 0.36, 1],
    ];
    for (final s in seats) {
      final x = vw / 2 + s[0] * laneHalfAtPin;
      final y = horizonY + (vh - horizonY) * s[1];
      final k = 0.55 + s[1] * 0.75;
      final mat = Paint()..color = const Color(0xFF2A2036);
      canvas.drawRect(
        Rect.fromLTWH(x - 22 * k, y - 30 * k, 44 * k, 5 * k),
        Paint()..color = const Color(0xFF3A2E48),
      );
      canvas.drawRect(
        Rect.fromLTWH(x - 14 * k, y - 25 * k, 28 * k, 25 * k),
        mat,
      );
    }
  }

  // ------------------------------------------------------------- playfield

  void _paintBalls(Canvas canvas) {
    for (final b in _sim.balls) {
      final c = _laneToScreen(b.x + b.lateral, b.u);
      final r = 13.0 * b.u;
      final a = b.alpha.clamp(0.0, 1.0);
      canvas.drawCircle(
        c,
        r,
        Paint()..color = const Color(0xFF223355).withValues(alpha: a),
      );
      canvas.drawCircle(
        Offset(c.dx - r * 0.3, c.dy - r * 0.3),
        r * 0.32,
        Paint()..color = const Color(0xFF5A6A9A).withValues(alpha: a * 0.8),
      );
    }
  }

  void _paintShots(Canvas canvas) {
    for (final s in _sim.shots) {
      final c = _laneToScreen(s.x, s.u);
      final r = 5.0 * s.u;
      canvas.drawCircle(c, r * 1.9, Paint()..color = const Color(0x33FFE08A));
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFE08A));
    }
  }

  void _paintPin(Canvas canvas) {
    final p = _laneToScreen(_sim.playerX, pinU);
    final h = 100.0 * pinU;
    final path = _pinPath(p.dx, p.dy, h);
    canvas.drawPath(path, Paint()..color = Palette.pin);
    canvas.save();
    canvas.clipPath(path);
    final stripe = Paint()..color = Palette.pinStripe;
    canvas.drawRect(Rect.fromLTWH(p.dx - h, p.dy - h * 0.78, h * 2, h * 0.07), stripe);
    canvas.drawRect(Rect.fromLTWH(p.dx - h, p.dy - h * 0.67, h * 2, h * 0.07), stripe);
    canvas.restore();
  }

  Path _pinPath(double cx, double baseY, double h) {
    final w = h * 0.44;
    final top = baseY - h;
    final p = Path();
    p.moveTo(cx, top);
    p.cubicTo(cx + w * 0.30, top, cx + w * 0.32, top + h * 0.18, cx + w * 0.26, top + h * 0.30);
    p.cubicTo(cx + w * 0.22, top + h * 0.40, cx + w * 0.50, top + h * 0.55, cx + w * 0.50, top + h * 0.78);
    p.cubicTo(cx + w * 0.50, top + h, cx - w * 0.50, top + h, cx - w * 0.50, top + h * 0.78);
    p.cubicTo(cx - w * 0.50, top + h * 0.55, cx - w * 0.22, top + h * 0.40, cx - w * 0.26, top + h * 0.30);
    p.cubicTo(cx - w * 0.32, top + h * 0.18, cx - w * 0.30, top, cx, top);
    p.close();
    return p;
  }

  // ------------------------------------------------------------------- HUD

  void _paintHud(Canvas canvas) {
    _text(
      canvas,
      'SCORE ${_sim.score.toString().padLeft(6, '0')}',
      const Offset(10, 14),
      const TextStyle(
        color: Palette.cream,
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
      ),
    );

    _text(
      canvas,
      'WAVE ${_sim.wave}',
      const Offset(10, 40),
      const TextStyle(color: Palette.dim, fontSize: 10, letterSpacing: 1),
    );

    // lean meter
    const segs = 12;
    const segW = 10.0;
    const gap = 2.0;
    final barW = segs * segW + (segs - 1) * gap;
    final bx = (vw - barW) / 2;
    const by = 18.0;
    _text(
      canvas,
      'LEAN',
      Offset(bx - 44, by + 1),
      const TextStyle(color: Palette.dim, fontSize: 10, letterSpacing: 1),
    );
    for (var i = 0; i < segs; i++) {
      final filled = i < (_sim.lean * segs).round();
      final f = i / segs;
      var col = Palette.green;
      if (f > 0.45) col = Palette.yellow;
      if (f > 0.72) col = Palette.orange;
      if (f > 0.88) col = Palette.danger;
      canvas.drawRect(
        Rect.fromLTWH(bx + i * (segW + gap), by, segW, 12),
        Paint()..color = filled ? col : const Color(0xFF1E2332),
      );
    }

    // lives
    _text(
      canvas,
      'PINS',
      Offset(vw - 62, 76),
      const TextStyle(color: Palette.dim, fontSize: 9, letterSpacing: 1),
    );
    for (var i = 0; i < GutterballSim.startingLives; i++) {
      final alive = i < _sim.lives;
      canvas.drawPath(
        _pinPath(vw - 24 - i * 20, 78, 26),
        Paint()..color = alive ? Palette.cream : const Color(0xFF3A2630),
      );
    }

    if (_sim.gameOver) {
      _text(
        canvas,
        'GAME OVER',
        Offset(vw / 2, vh * 0.44),
        const TextStyle(
          color: Palette.cream,
          fontSize: 26,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
        center: true,
      );
      _text(
        canvas,
        'tap to rebuild the rack',
        Offset(vw / 2, vh * 0.44 + 36),
        const TextStyle(color: Palette.dim, fontSize: 11, letterSpacing: 1),
        center: true,
      );
    }
  }

  void _text(
    Canvas canvas,
    String s,
    Offset at,
    TextStyle style, {
    bool center = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = center ? at.dx - tp.width / 2 : at.dx;
    tp.paint(canvas, Offset(dx, at.dy));
  }
}
