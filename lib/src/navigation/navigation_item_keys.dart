import 'package:flutter/foundation.dart';

// Keep implementation keys distinct from caller-supplied ValueKeys.
class _ItemKey extends ValueKey<Object> {
  const _ItemKey(super.value);
}

/// Keep focus and pending gestures with a destination when its slot changes.
/// A unique label survives icon and badge updates. Only use the default icon
/// or accessible name to distinguish repeated labels (including icon-only
/// tabs). Identical destinations retain their relative order.
List<LocalKey> navigationItemKeys(
  List<String> labels, {
  Object? Function(int)? distinguish,
}) {
  final seen = <String>{};
  final repeated = <String>{
    for (final label in labels)
      if (!seen.add(label)) label,
  };
  final occurrences = <(String, Object?), int>{};
  return List.generate(labels.length, (index) {
    final label = labels[index];
    if (!repeated.contains(label)) return _ItemKey(label);
    final identity = (label, distinguish?.call(index));
    final occurrence = occurrences.update(
      identity,
      (value) => value + 1,
      ifAbsent: () => 0,
    );
    return _ItemKey((identity, occurrence));
  });
}
