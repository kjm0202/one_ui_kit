import 'dart:math' as math;

/// Android LinearLayout allocates integer shares of the remaining pixels.
/// Each child passes any fractional residue to the following children.
List<int> spinnerShares(int pixels, List<int> weights) {
  var remaining = weights.reduce((a, b) => a + b);
  final shares = <int>[];
  for (final weight in weights) {
    final share = pixels * weight ~/ remaining;
    pixels -= share;
    remaining -= weight;
    shares.add(math.max(1, share));
  }
  return shares;
}
