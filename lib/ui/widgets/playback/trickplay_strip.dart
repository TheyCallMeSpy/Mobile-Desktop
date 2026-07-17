import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:moonfin_design/moonfin_design.dart';

import '../../../data/models/trickplay_info.dart';
import 'trickplay_tile_image.dart';

/// Netflix-style filmstrip preview (issue #143): a fixed row of thumbnail
/// slots centered on the current fake-timeline scrub position. The center
/// slot is the active one; slots with a null [tile] (out of range - past
/// the start/end of the media) render invisible but keep their layout
/// space, so the strip doesn't visibly shift width as you scrub near an
/// edge. Presentational only - slot resolution happens in the caller via
/// [TrickplayStripResolver].
class TrickplayStrip extends StatelessWidget {
  final List<TrickplayTile?> slots;
  final String timeLabel;
  final double slotWidth;
  final double slotSpacing;

  const TrickplayStrip({
    super.key,
    required this.slots,
    required this.timeLabel,
    required this.slotWidth,
    this.slotSpacing = AppSpacing.spaceXs,
  });

  @override
  Widget build(BuildContext context) {
    final centerIndex = slots.length ~/ 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) SizedBox(width: slotSpacing),
              _StripSlot(
                tile: slots[i],
                width: slotWidth,
                active: i == centerIndex,
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.spaceXs),
        Text(
          timeLabel,
          style: const TextStyle(
            color: Colors.white,
            fontSize: AppTypography.fontSizeXs,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StripSlot extends StatelessWidget {
  final TrickplayTile? tile;
  final double width;
  final bool active;

  const _StripSlot({required this.tile, required this.width, required this.active});

  @override
  Widget build(BuildContext context) {
    final tile = this.tile;
    final height = tile != null
        ? width * (tile.thumbHeight / tile.thumbWidth)
        : width * 9 / 16;
    return AnimatedOpacity(
      opacity: tile == null ? 0 : 1,
      duration: const Duration(milliseconds: 150),
      child: AnimatedScale(
        scale: active ? 1.0 : 0.85,
        duration: const Duration(milliseconds: 150),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: AppRadius.circular(8),
            border: active
                ? Border.all(color: Colors.white, width: 2)
                : Border.fromBorderSide(ThemeRegistry.active.borders.cardBorder),
          ),
          child: tile == null
              ? null
              : ClipRRect(
                  borderRadius: AppRadius.circular(7),
                  child: TrickplayTileImage(
                    sheet: CachedNetworkImageProvider(
                      tile.url,
                      headers: tile.headers.isEmpty ? null : tile.headers,
                    ),
                    sourceRect: tile.sourceRect,
                    thumbWidth: tile.thumbWidth,
                    thumbHeight: tile.thumbHeight,
                    tileWidth: tile.tileWidth,
                    tileHeight: tile.tileHeight,
                  ),
                ),
        ),
      ),
    );
  }
}
