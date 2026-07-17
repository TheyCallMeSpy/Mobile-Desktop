import 'trickplay_info.dart';

/// Decides which trickplay sprite sheets to warm ahead of need. Pure - the
/// caller turns the returned sheet indexes into URLs and does the actual
/// `precacheImage` calls.
class TrickplayPrefetchPlanner {
  const TrickplayPrefetchPlanner._();

  // Resolves against the last real millisecond, not totalDuration itself -
  // when totalDuration lands exactly on an interval*tilesPerImage boundary,
  // resolving it directly would point one sheet past the last one that
  // actually has content (and likely a 404 on the server).
  static int _lastSheetIndex(TrickplayInfo info, Duration totalDuration) {
    final lastMs = (totalDuration.inMilliseconds - 1).clamp(
      0,
      totalDuration.inMilliseconds,
    );
    return info.resolveTile(Duration(milliseconds: lastMs)).imageIndex;
  }

  /// D-pad case: remote seeking is incremental and can only move in the
  /// direction currently being pressed, so only that side is worth warming.
  static List<int> planImageIndexes({
    required TrickplayInfo info,
    required Duration position,
    required Duration totalDuration,
    required bool directionForward,
    int sheetsAhead = 2,
  }) {
    final currentIndex = info.resolveTile(position).imageIndex;
    final lastIndex = _lastSheetIndex(info, totalDuration);
    final indexes = <int>[];
    for (var i = 1; i <= sheetsAhead; i++) {
      final target = directionForward ? currentIndex + i : currentIndex - i;
      if (target < 0 || target > lastIndex) break;
      indexes.add(target);
    }
    return indexes;
  }

  /// Touch/mouse case: a drag can jump anywhere, so warm the whole title
  /// instead of guessing a direction - trickplay sets are small (~1.1MB per
  /// 5 minutes). Ordered nearest-to-[position] outward, so a scrub started
  /// mid-prefetch still hits warm tiles near where the user actually is
  /// first. [maxSheets] caps it for very long content, mirroring the same
  /// safety clamp used for the native tvOS trickplay payload.
  static List<int> planAllImageIndexes({
    required TrickplayInfo info,
    required Duration position,
    required Duration totalDuration,
    int maxSheets = 128,
  }) {
    final currentIndex = info.resolveTile(position).imageIndex;
    final lastIndex = _lastSheetIndex(info, totalDuration);
    final all = List.generate(lastIndex + 1, (i) => i);
    all.sort((a, b) => (a - currentIndex).abs().compareTo((b - currentIndex).abs()));
    return all.length > maxSheets ? all.sublist(0, maxSheets) : all;
  }
}
