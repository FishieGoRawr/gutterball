import 'package:material_ui/material_ui.dart';

/// Colours shared by the renderer. Kept in one place so the baked alley
/// background can replace the procedural one without touching the HUD.
class Palette {
  static const bg = Color(0xFF05060C);
  static const ceiling = Color(0xFF0A0A12);
  static const farWall = Color(0xFF1A1A26);
  static const wood = Color(0xFFA87838);
  static const gutter = Color(0xFF0A0A10);
  static const carpet = Color(0xFF1E1436);
  static const pin = Color(0xFFEAE4D4);
  static const pinStripe = Color(0xFFC0392B);
  static const cream = Color(0xFFEEE6CC);
  static const amber = Color(0xFFF0A020);
  static const dim = Color(0xFF7A8298);
  static const crt = Color(0xFF3AFF8A);
  static const crtDark = Color(0xFF0A2A18);
  static const danger = Color(0xFFCC3626);
  static const green = Color(0xFF3F8A64);
  static const yellow = Color(0xFFA89A34);
  static const orange = Color(0xFFB0562C);

  static const confetti = <Color>[
    Color(0xFFC84A8A),
    Color(0xFF2A9AA8),
    Color(0xFFD8B840),
    Color(0xFF4AA84A),
    Color(0xFF7A4AA8),
    Color(0xFFD07030),
    Color(0xFF3A5AC8),
  ];
}
