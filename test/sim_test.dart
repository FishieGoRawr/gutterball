import 'package:flutter_test/flutter_test.dart';
import 'package:gutterball/src/sim.dart';

void main() {
  test('standing still never raises the lean meter', () {
    final sim = GutterballSim(seed: 3);
    for (var i = 0; i < 100; i++) {
      sim.update(0.02);
    }
    expect(sim.lean, 0);
  });

  test('moving raises the lean meter and standing still lowers it', () {
    final sim = GutterballSim(seed: 3);
    sim.setTarget(1.0);
    for (var i = 0; i < 20; i++) {
      sim.update(0.02);
    }
    final peak = sim.lean;
    expect(peak, greaterThan(0.0));
    sim.setTarget(sim.playerX);
    for (var i = 0; i < 60; i++) {
      sim.update(0.02);
    }
    expect(sim.lean, lessThan(peak));
  });

  test('continuous movement fills the meter and topples a pin', () {
    final sim = GutterballSim(seed: 3);
    for (var i = 0; i < 600; i++) {
      if (i % 25 == 0) {
        sim.setTarget((i ~/ 25) % 2 == 0 ? -1.0 : 1.0);
      }
      sim.update(0.02);
      if (sim.lives < GutterballSim.startingLives) break;
    }
    expect(sim.lives, lessThan(GutterballSim.startingLives));
  });

  test('a shot deflects an incoming ball and scores', () {
    final sim = GutterballSim(seed: 5);
    var guard = 0;
    while (sim.balls.isEmpty && guard++ < 200) {
      sim.update(0.02);
    }
    expect(sim.balls, isNotEmpty);
    sim.playerX = sim.balls.first.x;
    sim.targetX = sim.playerX;
    for (var i = 0; i < 200; i++) {
      sim.update(0.02);
      if (sim.deflects > 0) break;
    }
    expect(sim.deflects, greaterThan(0));
    expect(sim.score, greaterThan(0));
  });

  test('a deflected ball never reaches the pin deck', () {
    final sim = GutterballSim(seed: 5);
    var guard = 0;
    while (sim.balls.isEmpty && guard++ < 200) {
      sim.update(0.02);
    }
    sim.playerX = sim.balls.first.x;
    sim.targetX = sim.playerX;
    for (var i = 0; i < 200; i++) {
      sim.update(0.02);
      if (sim.deflects > 0) break;
    }
    expect(sim.balls.every((b) => b.deflected || b.u < 0.9), isTrue);
  });

  test('a ball that reaches the pin deck costs a pin, wherever it lands', () {
    final sim = GutterballSim(seed: 9);
    // Stand still and deflect nothing: the first ball must knock a pin down.
    for (var i = 0; i < 400; i++) {
      sim.update(0.02);
      if (sim.lives < GutterballSim.startingLives) break;
    }
    expect(sim.lives, lessThan(GutterballSim.startingLives));
  });

  test('losing every pin ends the game, and reset restores it', () {
    final sim = GutterballSim(seed: 2);
    for (var i = 0; i < 3000 && !sim.gameOver; i++) {
      sim.update(0.02);
    }
    expect(sim.gameOver, isTrue);
    expect(sim.lives, 0);

    sim.reset();
    expect(sim.gameOver, isFalse);
    expect(sim.lives, GutterballSim.startingLives);
    expect(sim.score, 0);
    expect(sim.balls, isEmpty);
  });

  test('target is clamped to the lane', () {
    final sim = GutterballSim(seed: 1);
    sim.setTarget(99);
    expect(sim.targetX, 1.0);
    sim.setTarget(-99);
    expect(sim.targetX, -1.0);
  });
}
