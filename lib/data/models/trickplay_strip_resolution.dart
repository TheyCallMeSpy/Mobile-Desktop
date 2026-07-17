/// Resolves the 5 fixed filmstrip positions (issue #143's "Trickplay
/// Strip") relative to a scrub position on the fake timeline. Pure - no
/// Flutter/network dependencies, so it's testable without pumping a widget.
class TrickplayStripResolver {
  const TrickplayStripResolver._();

  /// [slotIndex] runs from `-(slotCount ~/ 2)` to `+(slotCount ~/ 2)`, e.g.
  /// -2..2 for the default 5-slot strip; 0 is always the centered/active
  /// slot. [targetPosition] is null and [inRange] is false whenever that
  /// slot would land outside `[0, totalDuration]` - the caller renders those
  /// as invisible rather than clamping them onto real content.
  static List<TrickplayStripSlot> resolve({
    required Duration fakeTimelinePosition,
    required Duration totalDuration,
    required int stepMs,
    int slotCount = 5,
  }) {
    assert(slotCount.isOdd && slotCount > 0);
    final half = slotCount ~/ 2;
    return List.generate(slotCount, (i) {
      final slotIndex = i - half;
      final targetMs =
          fakeTimelinePosition.inMilliseconds + slotIndex * stepMs;
      final inRange = targetMs >= 0 && targetMs <= totalDuration.inMilliseconds;
      return TrickplayStripSlot(
        slotIndex: slotIndex,
        targetPosition: inRange ? Duration(milliseconds: targetMs) : null,
        inRange: inRange,
      );
    }, growable: false);
  }
}

class TrickplayStripSlot {
  final int slotIndex;
  final Duration? targetPosition;
  final bool inRange;

  const TrickplayStripSlot({
    required this.slotIndex,
    required this.targetPosition,
    required this.inRange,
  });
}
