import 'dart:math' as math;

/// Pure sizing/positioning math shared by the real player's trickplay
/// preview and the settings screen's live preview sample.
class TrickplayPreviewLayout {
  const TrickplayPreviewLayout._();

  /// Matches the seekbar Slider's RoundSliderThumbShape radius.
  static const seekThumbRadius = 7.0;

  static double trackXForPosition({
    required double positionMs,
    required double durationMs,
    required double trackWidth,
  }) {
    final fraction = durationMs > 0
        ? (positionMs / durationMs).clamp(0.0, 1.0)
        : 0.0;
    return seekThumbRadius +
        fraction * math.max(trackWidth - 2 * seekThumbRadius, 0.0);
  }

  /// Centered on the track unless [followScrub], in which case it tracks
  /// the seek thumb, clamped to stay fully on-screen.
  static double resolveSingleLeft({
    required double positionMs,
    required double durationMs,
    required double trackWidth,
    required double tileWidth,
    required bool followScrub,
  }) {
    if (!followScrub) return (trackWidth - tileWidth) / 2;
    final thumbX = trackXForPosition(
      positionMs: positionMs,
      durationMs: durationMs,
      trackWidth: trackWidth,
    );
    return (thumbX - tileWidth / 2)
        .clamp(0.0, math.max(0.0, trackWidth - tileWidth))
        .toDouble();
  }

  /// How many filmstrip slots fit on each side of [mainTileLeft]. Always
  /// spawns one extra full-size slot past what fully fits, so the edge
  /// tile genuinely overflows and gets clipped by a real boundary instead
  /// of being shrunk to look cropped. [overflowMargin] is the gap between
  /// [trackWidth] and whatever actually clips the strip (screen or video
  /// frame), so the overflow slot is judged against the true edge.
  static TrickplayStripLayout resolveStrip({
    required double mainTileLeft,
    required double trackWidth,
    required double tileWidth,
    required double spacing,
    int maxSlotsPerSide = 500,
    double overflowMargin = 0,
  }) {
    final step = tileWidth + spacing;
    if (step <= 0) {
      return TrickplayStripLayout(
        leftCount: 0,
        rightCount: 0,
        leftOffset: mainTileLeft,
      );
    }
    final leftCount = (((mainTileLeft + overflowMargin) / step).floor() + 1)
        .clamp(0, maxSlotsPerSide);
    final rightCount =
        (((trackWidth + overflowMargin - mainTileLeft - tileWidth) / step)
                .floor() +
            1)
            .clamp(0, maxSlotsPerSide);
    return TrickplayStripLayout(
      leftCount: leftCount,
      rightCount: rightCount,
      leftOffset: mainTileLeft - leftCount * step,
    );
  }

  /// Space reserved below the preview's resting position (seekbar,
  /// controls, safe area) - measured live, plus a small buffer.
  static const verticalTravelBottomMargin = 150.0;

  /// 0-100% of the way from resting position to [maxTravel] above it.
  static double resolveVerticalTravel(
    int verticalPositionPercent, {
    required double maxTravel,
  }) {
    final percent = verticalPositionPercent.clamp(0, 100) / 100;
    return percent * math.max(maxTravel, 0.0);
  }

  /// Measured rendered height of the time label at fontSizeXs.
  static const timeLabelAllowance = 22.0;

  /// Total height the preview occupies - just [tileHeight], or with the
  /// label's height and spacing added when [hasLabel].
  static double resolvePreviewHeight({
    required double tileHeight,
    required double labelSpacing,
    required bool hasLabel,
  }) {
    return hasLabel
        ? tileHeight + labelSpacing + timeLabelAllowance
        : tileHeight;
  }

  /// Tile size as a fraction of [trackWidth] (30% at the slider's max),
  /// not the trickplay file's native resolution. [scalePercent] is the
  /// Preview Size setting's raw 10-100 value, mapped here onto a
  /// 0.5x-2.0x multiplier. [aspect] is thumbHeight/thumbWidth. Capped by
  /// [maxHeightBudget].
  static TrickplayTileSize resolveTileSize({
    required double trackWidth,
    required int scalePercent,
    required double aspect,
    required double maxHeightBudget,
  }) {
    final scale = 0.5 + (scalePercent.clamp(10, 100) - 10) / 90 * 1.5;
    final safeHeightBudget = math.max(maxHeightBudget, 32.0);
    final width = math.min(
      (trackWidth * 0.3 * scale)
          .clamp(24.0, math.max(trackWidth, 24.0))
          .toDouble(),
      safeHeightBudget / aspect,
    );
    return TrickplayTileSize(width: width, height: width * aspect);
  }
}

class TrickplayTileSize {
  final double width;
  final double height;

  const TrickplayTileSize({required this.width, required this.height});
}

class TrickplayStripLayout {
  final int leftCount;
  final int rightCount;
  final double leftOffset;

  const TrickplayStripLayout({
    required this.leftCount,
    required this.rightCount,
    required this.leftOffset,
  });

  int get slotCount => leftCount + 1 + rightCount;
  int get highlightIndex => leftCount;
}
