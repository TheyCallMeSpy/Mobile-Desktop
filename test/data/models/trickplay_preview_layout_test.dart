import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/data/models/trickplay_preview_layout.dart';

void main() {
  group('TrickplayPreviewLayout.trackXForPosition', () {
    test('position 0 sits at the thumb radius inset', () {
      final x = TrickplayPreviewLayout.trackXForPosition(
        positionMs: 0,
        durationMs: 100000,
        trackWidth: 1000,
      );
      expect(x, TrickplayPreviewLayout.seekThumbRadius);
    });

    test('position at duration sits at the far inset', () {
      final x = TrickplayPreviewLayout.trackXForPosition(
        positionMs: 100000,
        durationMs: 100000,
        trackWidth: 1000,
      );
      expect(x, 1000 - TrickplayPreviewLayout.seekThumbRadius);
    });

    test('zero duration does not divide by zero', () {
      final x = TrickplayPreviewLayout.trackXForPosition(
        positionMs: 500,
        durationMs: 0,
        trackWidth: 1000,
      );
      expect(x, TrickplayPreviewLayout.seekThumbRadius);
    });
  });

  group('TrickplayPreviewLayout.resolveSingleLeft', () {
    test('centered on the track when not following scrub', () {
      final left = TrickplayPreviewLayout.resolveSingleLeft(
        positionMs: 10000,
        durationMs: 100000,
        trackWidth: 1000,
        tileWidth: 200,
        followScrub: false,
      );
      expect(left, (1000 - 200) / 2);
    });

    test('tracks the thumb when following scrub', () {
      final left = TrickplayPreviewLayout.resolveSingleLeft(
        positionMs: 50000,
        durationMs: 100000,
        trackWidth: 1000,
        tileWidth: 200,
        followScrub: true,
      );
      final thumbX = TrickplayPreviewLayout.trackXForPosition(
        positionMs: 50000,
        durationMs: 100000,
        trackWidth: 1000,
      );
      expect(left, thumbX - 100);
    });

    test('stays fully on-screen near the left edge while following', () {
      final left = TrickplayPreviewLayout.resolveSingleLeft(
        positionMs: 0,
        durationMs: 100000,
        trackWidth: 1000,
        tileWidth: 200,
        followScrub: true,
      );
      expect(left, greaterThanOrEqualTo(0.0));
    });

    test('stays fully on-screen near the right edge while following', () {
      final left = TrickplayPreviewLayout.resolveSingleLeft(
        positionMs: 100000,
        durationMs: 100000,
        trackWidth: 1000,
        tileWidth: 200,
        followScrub: true,
      );
      expect(left, lessThanOrEqualTo(1000 - 200));
    });
  });

  group('TrickplayPreviewLayout.resolveStrip', () {
    test('fills evenly on both sides when the main tile is centered', () {
      // trackWidth 1000, tileWidth 100, spacing 0 -> step 100. Main tile
      // centered at left=450 (spans 450-550, i.e. the track's center).
      final layout = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 450,
        trackWidth: 1000,
        tileWidth: 100,
        spacing: 0,
      );
      expect(layout.leftCount, layout.rightCount);
      expect(layout.slotCount, layout.leftCount * 2 + 1);
    });

    test('spawns fewer slots on the left when main tile is near the left edge', () {
      final layout = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 10,
        trackWidth: 1000,
        tileWidth: 100,
        spacing: 0,
      );
      expect(layout.leftCount, lessThan(layout.rightCount));
    });

    test('spawns fewer slots on the right when main tile is near the right edge', () {
      final layout = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 890,
        trackWidth: 1000,
        tileWidth: 100,
        spacing: 0,
      );
      expect(layout.rightCount, lessThan(layout.leftCount));
    });

    test('leftOffset places the highlighted slot exactly at mainTileLeft', () {
      final layout = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 273,
        trackWidth: 1000,
        tileWidth: 80,
        spacing: 8,
      );
      final highlightSlotLeft =
          layout.leftOffset + layout.leftCount * (80 + 8);
      expect(highlightSlotLeft, closeTo(273, 0.001));
    });

    test(
      'always spawns exactly one full-size slot beyond the last one that '
      'fully fits, genuinely overflowing the track rather than being '
      'shrunk to fit',
      () {
        // tileWidth 100, spacing 10 -> step 110. The highlighted tile's
        // right edge sits at 995 (mainTileLeft 895 + tileWidth 100), 5px
        // shy of the 1000-wide track - no further whole tile fully fits,
        // but rightCount should still be 1: one slot, at the full 100px
        // tileWidth, whose own right edge (895 + 110 + 100 = 1105) lands
        // well past the track - genuinely overflowing it, not resized to
        // stop exactly at the edge.
        final layout = TrickplayPreviewLayout.resolveStrip(
          mainTileLeft: 895,
          trackWidth: 1000,
          tileWidth: 100,
          spacing: 10,
        );
        expect(layout.rightCount, 1);
      },
    );

    test(
      'still spawns the overflow slot on the left even at a true edge',
      () {
        // Mirror of the above: mainTileLeft 5 is close enough to the left
        // edge that no whole left-wing tile fully fits, but the strip
        // still spawns exactly one full-size overflow slot (5 - 110 =
        // -105, well past the left edge) rather than leaving that side
        // bare.
        final layout = TrickplayPreviewLayout.resolveStrip(
          mainTileLeft: 5,
          trackWidth: 1000,
          tileWidth: 100,
          spacing: 10,
        );
        expect(layout.leftCount, 1);
      },
    );

    test(
      'does not run away spawning full slots indefinitely when there is '
      'plenty of room',
      () {
        // trackWidth 1000, tileWidth 50, spacing 0 -> step 50, starting
        // near the left edge - most of the track is available to the
        // right, but rightCount should still reflect exactly how many
        // whole tiles fit plus the one guaranteed overflow slot, not an
        // unbounded spawn.
        final layout = TrickplayPreviewLayout.resolveStrip(
          mainTileLeft: 10,
          trackWidth: 1000,
          tileWidth: 50,
          spacing: 0,
        );
        // Whole tiles fully fit for k where 10 + k*50 + 50 <= 1000 -> k<=18.8
        // -> 18 whole tiles, plus 1 overflow slot -> 19.
        expect(layout.rightCount, 19);
      },
    );

    test(
      'overflowMargin lets the overflow slot reach further before it '
      'stops counting as fitting, without moving leftOffset',
      () {
        // Realistic settings-preview geometry (see
        // TrickplaySettingsPreview): the slider track sits inset by 8px
        // from the true video frame edge on each side, so with no margin
        // the overflow slot's boundary check only sees the narrower
        // 340px track, but the frame it's actually clipped by is 356px
        // wide (340 + 2*8).
        const mainTileLeft = 95.6;
        const trackWidth = 340.0;
        const tileWidth = 51.0;
        const spacing = 4.0;

        final withoutMargin = TrickplayPreviewLayout.resolveStrip(
          mainTileLeft: mainTileLeft,
          trackWidth: trackWidth,
          tileWidth: tileWidth,
          spacing: spacing,
        );
        final withMargin = TrickplayPreviewLayout.resolveStrip(
          mainTileLeft: mainTileLeft,
          trackWidth: trackWidth,
          tileWidth: tileWidth,
          spacing: spacing,
          overflowMargin: 8,
        );

        // Verified against a live debug trace of this exact geometry.
        expect(withMargin.leftCount, 2);
        expect(withMargin.rightCount, 4);
        expect(withMargin.leftOffset, closeTo(-14.4, 0.001));
        // leftOffset only anchors the row to mainTileLeft/trackWidth's own
        // origin - it doesn't shift just because more of the row is now
        // allowed to overflow past that origin.
        expect(withMargin.leftOffset, withoutMargin.leftOffset);
      },
    );

    test('overflowMargin of 0 behaves exactly like omitting it', () {
      final withZero = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 273,
        trackWidth: 1000,
        tileWidth: 80,
        spacing: 8,
        overflowMargin: 0,
      );
      final omitted = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 273,
        trackWidth: 1000,
        tileWidth: 80,
        spacing: 8,
      );
      expect(withZero.leftCount, omitted.leftCount);
      expect(withZero.rightCount, omitted.rightCount);
      expect(withZero.leftOffset, omitted.leftOffset);
    });

    test('maxSlotsPerSide guards against a degenerate near-zero tile size', () {
      final layout = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 500,
        trackWidth: 1000,
        tileWidth: 0.001,
        spacing: 0,
        maxSlotsPerSide: 50,
      );
      expect(layout.leftCount, lessThanOrEqualTo(50));
      expect(layout.rightCount, lessThanOrEqualTo(50));
    });

    test('a literal-zero step returns no wing tiles instead of throwing', () {
      final layout = TrickplayPreviewLayout.resolveStrip(
        mainTileLeft: 50,
        trackWidth: 1000,
        tileWidth: 0,
        spacing: 0,
      );
      expect(layout.leftCount, 0);
      expect(layout.rightCount, 0);
      expect(layout.leftOffset, 50);
    });
  });

  group('TrickplayPreviewLayout.resolveVerticalTravel', () {
    test('0% stays at the resting position (no travel)', () {
      final travel = TrickplayPreviewLayout.resolveVerticalTravel(
        0,
        maxTravel: 100,
      );
      expect(travel, 0);
    });

    test('100% travels the full distance to the ceiling', () {
      final travel = TrickplayPreviewLayout.resolveVerticalTravel(
        100,
        maxTravel: 100,
      );
      expect(travel, 100);
    });

    test('50% travels halfway to the ceiling', () {
      final travel = TrickplayPreviewLayout.resolveVerticalTravel(
        50,
        maxTravel: 100,
      );
      expect(travel, 50);
    });

    test('out-of-range percentages are clamped into 0-100', () {
      expect(
        TrickplayPreviewLayout.resolveVerticalTravel(-20, maxTravel: 100),
        0,
      );
      expect(
        TrickplayPreviewLayout.resolveVerticalTravel(150, maxTravel: 100),
        100,
      );
    });

    test('never exceeds a caller-supplied small maxTravel', () {
      final travel = TrickplayPreviewLayout.resolveVerticalTravel(
        100,
        maxTravel: 12,
      );
      expect(travel, lessThanOrEqualTo(12));
    });
  });

  group('TrickplayPreviewLayout.resolvePreviewHeight', () {
    test('equals tileHeight alone when there is no label', () {
      final height = TrickplayPreviewLayout.resolvePreviewHeight(
        tileHeight: 150,
        labelSpacing: 4,
        hasLabel: false,
      );
      expect(height, 150);
    });

    test('adds labelSpacing and the label allowance when there is a label', () {
      final height = TrickplayPreviewLayout.resolvePreviewHeight(
        tileHeight: 150,
        labelSpacing: 4,
        hasLabel: true,
      );
      expect(
        height,
        150 + 4 + TrickplayPreviewLayout.timeLabelAllowance,
      );
    });
  });

  group('TrickplayPreviewLayout.resolveTileSize', () {
    // scalePercent 40 is the Preview Size slider value that maps onto a
    // 1.0x multiplier (0.5 + (40-10)/90*1.5); 100 maps onto 2.0x, 10 maps
    // onto 0.5x - see resolveTileSize's own doc comment for the mapping.
    test('30% of track width at the multiplier-1.0x slider value', () {
      final size = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 40,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      expect(size.width, closeTo(300, 0.001));
      expect(size.height, closeTo(300 * 9 / 16, 0.001));
    });

    test('scalePercent linearly adjusts width', () {
      final size = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 100,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      expect(size.width, closeTo(600, 0.001));
    });

    test('never shrinks below the 24px floor', () {
      final size = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 10,
        scalePercent: 10,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      expect(size.width, greaterThanOrEqualTo(24.0));
    });

    test('height never exceeds maxHeightBudget regardless of trackWidth', () {
      final size = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 3800,
        scalePercent: 100,
        aspect: 9 / 16,
        maxHeightBudget: 100,
      );
      expect(size.height, lessThanOrEqualTo(100.0 + 0.001));
    });

    test('respects the tile aspect ratio in both dimensions', () {
      final size = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 40,
        aspect: 3 / 4,
        maxHeightBudget: 1000,
      );
      expect(size.height / size.width, closeTo(3 / 4, 0.001));
    });

    test('clamps a scalePercent below 10 to the 0.5x floor', () {
      final atFloor = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 0,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      final atMin = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 10,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      expect(atFloor.width, closeTo(atMin.width, 0.001));
    });

    test('clamps a scalePercent above 100 to the 2.0x ceiling', () {
      final atCeiling = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 150,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      final atMax = TrickplayPreviewLayout.resolveTileSize(
        trackWidth: 1000,
        scalePercent: 100,
        aspect: 9 / 16,
        maxHeightBudget: 1000,
      );
      expect(atCeiling.width, closeTo(atMax.width, 0.001));
    });
  });
}
