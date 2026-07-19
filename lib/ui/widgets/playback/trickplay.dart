import 'package:flutter/material.dart';
import 'package:moonfin_design/moonfin_design.dart';

import '../../../preference/preference_constants.dart';

/// Maps a stored [ZoomMode] to the BoxFit real playback uses for it, so
/// the settings preview's Full-mode framing always matches real playback.
BoxFit zoomModeToBoxFit(ZoomMode mode) => switch (mode) {
  ZoomMode.fit => BoxFit.contain,
  ZoomMode.autoCrop => BoxFit.cover,
  ZoomMode.stretch => BoxFit.fill,
};

/// Shared tile chrome/layout for Single mode, Strip mode, and the settings
/// screen's fake preview - one widget instead of three near-duplicates.
/// Only owns the chrome (border, rounding, highlight, fade, spawn layout,
/// time label); [content] supplies what's drawn inside each slot.
class Trickplay extends StatelessWidget {
  /// Content for the slot at relative offset [slotIndex] (0 is the
  /// highlighted tile). Null renders faded out but still reserves layout
  /// space, so the strip doesn't resize as slots enter/exit range.
  final Widget? Function(int slotIndex) content;

  /// Wing tiles to spawn left/right of the highlight - 0/0 for Single mode.
  /// Includes the overflow slot each side always spawns past what fully
  /// fits (see [TrickplayPreviewLayout.resolveStrip]), which genuinely
  /// extends past the track until an ancestor clips it.
  final int leftCount;
  final int rightCount;

  /// Shown under the highlighted slot. Null while actively scrubbing,
  /// since the seekbar's own readout already covers that case.
  final String? timeLabel;

  // Unused when [fillFrame] is set - a full-bleed cover fills its box.
  final double tileWidth;
  final double tileHeight;
  final double slotSpacing;

  /// Full-screen cover mode: no border/rounding/glow/label, just the
  /// highlighted tile filling its box. Implies leftCount/rightCount of 0.
  final bool fillFrame;

  const Trickplay({
    super.key,
    required this.content,
    this.leftCount = 0,
    this.rightCount = 0,
    this.timeLabel,
    this.tileWidth = 0,
    this.tileHeight = 0,
    this.slotSpacing = AppSpacing.spaceXs,
    this.fillFrame = false,
  });

  @override
  Widget build(BuildContext context) {
    if (fillFrame) {
      return _TrickplayTileChrome(
        content: content(0),
        width: null,
        height: null,
        active: true,
        fillFrame: true,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var slotIndex = -leftCount; slotIndex <= rightCount; slotIndex++) ...[
              if (slotIndex > -leftCount) SizedBox(width: slotSpacing),
              _TrickplayTileChrome(
                // Keyed by slot position, not content: during a drag every
                // slot's content changes almost every frame, so keying by
                // content would tear down and reinflate each Image instead
                // of updating it in place.
                key: ValueKey(slotIndex),
                content: content(slotIndex),
                width: tileWidth,
                height: tileHeight,
                active: slotIndex == 0,
              ),
            ],
          ],
        ),
        if (timeLabel != null) ...[
          const SizedBox(height: AppSpacing.spaceXs),
          // A label cell per slot, matching the slot row's widths/spacing,
          // so it lands under whichever slot is actually highlighted.
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var slotIndex = -leftCount; slotIndex <= rightCount; slotIndex++) ...[
                if (slotIndex > -leftCount) SizedBox(width: slotSpacing),
                SizedBox(
                  width: tileWidth,
                  child: slotIndex == 0
                      ? Text(
                          timeLabel!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: AppTypography.fontSizeXs,
                          ),
                        )
                      : null,
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _TrickplayTileChrome extends StatelessWidget {
  final Widget? content;
  final double? width;
  final double? height;
  final bool active;
  final bool fillFrame;

  const _TrickplayTileChrome({
    super.key,
    required this.content,
    required this.width,
    required this.height,
    required this.active,
    this.fillFrame = false,
  });

  @override
  Widget build(BuildContext context) {
    // No scale animation on [active]: fast scrubbing changes the highlight
    // many times a second, faster than a transition can finish, so tiles
    // were visibly caught mid-transition. The border alone is enough.
    // Highlight follows the active theme (accent border + focus glow)
    // instead of a hardcoded ring. Full-screen mode skips all of this -
    // it should read as the video itself, not a tile card.
    final borderTokens = ThemeRegistry.active.borders;
    final decorated = Container(
      width: width,
      height: height,
      decoration: fillFrame
          ? const BoxDecoration(color: Colors.black)
          : BoxDecoration(
              color: Colors.black,
              borderRadius: AppRadius.circular(8),
              border: active
                  ? Border.all(color: AppColorScheme.accent, width: 2)
                  : Border.fromBorderSide(borderTokens.cardBorder),
              boxShadow: active && borderTokens.focusGlow.isNotEmpty
                  ? borderTokens.focusGlow
                  : null,
            ),
      child: content == null
          ? null
          // fillFrame content comes from TrickplayTileImage, which crops
          // via an unclipped OverflowBox - ClipRect stops neighboring
          // sprite-sheet tiles from bleeding in around the edges.
          : (fillFrame
                ? ClipRect(child: content)
                : ClipRRect(
                    borderRadius: AppRadius.circular(7),
                    child: content,
                  )),
    );
    if (fillFrame) return decorated;
    return AnimatedOpacity(
      opacity: content == null ? 0 : 1,
      duration: const Duration(milliseconds: 150),
      child: decorated,
    );
  }
}
