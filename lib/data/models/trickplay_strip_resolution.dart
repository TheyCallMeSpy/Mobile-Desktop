/// Resolves the filmstrip's slot positions (issue #143's "Trickplay Strip")
/// relative to a scrub position on the fake timeline. Pure - no Flutter/
/// network dependencies, so it's testable without pumping a widget.
class TrickplayStripResolver {
  const TrickplayStripResolver._();

  /// [highlightIndex] is which slot (0-based) shows [fakeTimelinePosition]
  /// itself, defaulting to the middle - pass it explicitly to spawn
  /// asymmetrically when the strip doesn't fit evenly on both sides.
  /// [slotIndex] on each returned slot is relative to [highlightIndex].
  /// [targetPosition] is null and [inRange] false whenever that slot would
  /// land outside `[0, totalDuration]`.
  static List<TrickplayStripSlot> resolve({
    required Duration fakeTimelinePosition,
    required Duration totalDuration,
    required int stepMs,
    int slotCount = 5,
    int? highlightIndex,
  }) {
    assert(slotCount > 0);
    final highlight = (highlightIndex ?? slotCount ~/ 2).clamp(
      0,
      slotCount - 1,
    );
    return List.generate(slotCount, (i) {
      final slotIndex = i - highlight;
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
