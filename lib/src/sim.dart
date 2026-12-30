import 'dart:math' as math;

/// One ball rolling down the lane toward the pins.
class IncomingBall {
  IncomingBall({required this.x, required this.u, required this.speed}) {
    prevU = u;
  }

  double x;

  /// 0.18 is the far end of the lane, 1.0 is arriving at the pins.
  double u;
  double prevU = 0;
  final double speed;

  bool deflected = false;
  double deflectDir = 1;
  double lateral = 0;
  double alpha = 1;
}

/// A ball fired back up the lane by the Return.
class Shot {
  Shot({required this.x, required this.u, required this.speed}) {
    prevU = u;
  }

  double x;
  double u;
  double prevU = 0;
  final double speed;
}

/// The whole game, with no rendering and no engine.
///
/// x runs -1 (left gutter) to 1 (right gutter). u is depth: 0.18 at the far
/// end of the lane, 1.0 at the pin deck.
class GutterballSim {
  GutterballSim({int seed = 1}) : _rng = math.Random(seed);

  // ---- tuning ----
  static const double uFar = 0.18;
  static const double uNear = 1.0;
  static const double maxMoveSpeed = 1.8;
  static const double leanRise = 0.34;
  static const double leanDecay = 0.22;
  static const double shotCooldown = 0.42;
  static const double shotSpeed = 1.9;
  static const double deflectX = 0.16;
  static const double waveLength = 14.0;
  static const int startingLives = 3;

  final math.Random _rng;

  double playerX = 0;
  double targetX = 0;
  double lean = 0;
  int lives = startingLives;
  int score = 0;
  int wave = 1;
  int deflects = 0;
  bool gameOver = false;

  double _cooldown = 0;
  double _spawnTimer = 0;
  double _waveTimer = 0;

  final List<IncomingBall> balls = [];
  final List<Shot> shots = [];

  double get spawnInterval => math.max(0.55, 1.7 - (wave - 1) * 0.12);
  double get ballSpeed => math.min(0.75, 0.26 + (wave - 1) * 0.025);

  void setTarget(double x) => targetX = x.clamp(-1.0, 1.0);

  void reset() {
    playerX = 0;
    targetX = 0;
    lean = 0;
    lives = startingLives;
    score = 0;
    wave = 1;
    deflects = 0;
    gameOver = false;
    _cooldown = 0;
    _spawnTimer = 0;
    _waveTimer = 0;
    balls.clear();
    shots.clear();
  }

  void update(double dt) {
    if (gameOver) return;
    final step = dt.clamp(0.0, 0.05);
    if (step <= 0) return;

    _movePin(step);
    if (gameOver) return;
    _advanceWave(step);
    _spawn(step);
    _fire(step);
    _moveProjectiles(step);
    _resolveDeflections();
    _resolveArrivals();
  }

  void _movePin(double dt) {
    final dx = targetX - playerX;
    final maxStep = maxMoveSpeed * dt;
    final double move;
    if (dx.abs() > maxStep) {
      move = dx.sign * maxStep;
    } else {
      move = dx;
    }
    playerX = (playerX + move).clamp(-1.0, 1.0);

    final effort = (move.abs() / dt / maxMoveSpeed).clamp(0.0, 1.0);
    if (effort > 0.05) {
      lean += leanRise * effort * dt;
    } else {
      lean -= leanDecay * dt;
    }

    if (lean >= 1.0) {
      lean = 1.0;
      _topple();
      return;
    }
    lean = lean.clamp(0.0, 1.0);
  }

  /// Maxing the lean meter topples you and costs a pin.
  void _topple() {
    lean = 0;
    _losePin();
  }

  void _losePin() {
    lives -= 1;
    if (lives <= 0) {
      lives = 0;
      gameOver = true;
    }
  }

  void _advanceWave(double dt) {
    _waveTimer += dt;
    if (_waveTimer >= waveLength) {
      _waveTimer -= waveLength;
      wave += 1;
    }
  }

  void _spawn(double dt) {
    _spawnTimer -= dt;
    if (_spawnTimer > 0) return;
    _spawnTimer += spawnInterval;
    final x = (_rng.nextDouble() * 2 - 1) * 0.85;
    balls.add(IncomingBall(x: x, u: uFar, speed: ballSpeed));
  }

  void _fire(double dt) {
    _cooldown -= dt;
    if (_cooldown > 0) return;
    _cooldown += shotCooldown;
    shots.add(Shot(x: playerX, u: uNear, speed: shotSpeed));
  }

  void _moveProjectiles(double dt) {
    for (final b in balls) {
      b.prevU = b.u;
      if (b.deflected) {
        b.lateral += b.deflectDir * 2.6 * dt;
        b.u += b.speed * 0.35 * dt;
        b.alpha -= 2.4 * dt;
      } else {
        b.u += b.speed * dt;
      }
    }
    for (final s in shots) {
      s.prevU = s.u;
      s.u -= s.speed * dt;
    }
  }

  /// A shot and a ball cross paths with the pin in the way.
  void _resolveDeflections() {
    final spent = <Shot>[];
    for (final s in shots) {
      if (s.u < uFar) {
        spent.add(s);
        continue;
      }
      for (final b in balls) {
        if (b.deflected) continue;
        final before = s.prevU - b.prevU;
        final after = s.u - b.u;
        if (before > 0 && after <= 0 && (s.x - b.x).abs() <= deflectX) {
          b.deflected = true;
          b.deflectDir = b.x >= s.x ? 1 : -1;
          score += 10;
          deflects += 1;
          spent.add(s);
          break;
        }
      }
    }
    shots.removeWhere(spent.contains);
  }

  void _resolveArrivals() {
    final gone = <IncomingBall>[];
    for (final b in balls) {
      if (b.deflected) {
        if (b.alpha <= 0 || b.u > 1.15) gone.add(b);
        continue;
      }
      if (b.u >= uNear) {
        _losePin();
        gone.add(b);
      }
    }
    balls.removeWhere(gone.contains);
  }
}
