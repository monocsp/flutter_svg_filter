import 'dart:math' as math;

/// The parameters of a touch "kick" on the taped polaroid, derived purely from
/// where (fractionally) the photo was touched. Pure and const so the
/// position→response mapping can be unit tested without a real gesture.
///
/// Model (developed with Codex): a tap imparts a damped response around the
/// tape pivot at `(0.555, 0.10)`. Torque grows with the lever arm, so:
/// * side / corner taps swing the photo toward the finger (rotation),
/// * central taps bounce vertically + pop slightly instead of swinging,
/// * taps near the tape barely move it.
class WobbleKick {
  const WobbleKick({
    required this.ampR,
    required this.freqR,
    required this.decayR,
    required this.ampB,
    required this.freqB,
    required this.decayB,
    required this.ampS,
  });

  /// Rotation swing: amplitude (rad, signed by side), frequency, damping.
  final double ampR;
  final double freqR;
  final double decayR;

  /// Vertical bounce: amplitude (logical px), frequency, damping.
  final double ampB;
  final double freqB;
  final double decayB;

  /// Scale-pop amplitude.
  final double ampS;

  /// Neutral kick (used before any touch).
  static const WobbleKick none = WobbleKick(
    ampR: 0,
    freqR: 12,
    decayR: 3.4,
    ampB: 0,
    freqB: 15,
    decayB: 5,
    ampS: 0,
  );

  static double _smooth01(double x) {
    x = x.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  /// Builds a kick from a fractional tap position (`fx`, `fy` in 0..1).
  factory WobbleKick.fromTap(double fx, double fy) {
    final double dx = fx - 0.555; // side of the tape: − left, + right
    final double dy = fy - 0.10; // below the tape
    final double down = _smooth01(dy / 0.90); // ~0 by the tape, →1 at the bottom
    final double side = _smooth01(dx.abs() / 0.55);
    final double strength = down * side; // corners max, centre/near-tape ~0
    final double centre = math.exp(-math.pow(dx / 0.18, 2).toDouble());
    return WobbleKick(
      ampR: (9 * math.pi / 180) * strength * dx.sign, // ≤ 9°, toward the finger
      freqR: 10.5 + 2.5 * (1 - down), // near-tape stiffer/faster
      decayR: 3.4 - 1.2 * strength, // strong corner flicks linger
      ampB: 3.0 * down * centre, // central taps bob
      freqB: 15.0 - 2.0 * down,
      decayB: 5.0 - down,
      ampS: 0.003 * down * centre,
    );
  }
}
