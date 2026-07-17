import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:moonfin_design/moonfin_design.dart';

import '../../../data/models/trickplay_info.dart';
import 'trickplay_tile_image.dart';

/// Single seek-preview thumbnail, shown while scrubbing. Presentational
/// only - sizing/scale and screen positioning are the caller's job.
class TrickplayPreview extends StatelessWidget {
  final TrickplayTile tile;
  final String timeLabel;
  final double displayWidth;

  const TrickplayPreview({
    super.key,
    required this.tile,
    required this.timeLabel,
    required this.displayWidth,
  });

  @override
  Widget build(BuildContext context) {
    final displayHeight = displayWidth * (tile.thumbHeight / tile.thumbWidth);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: displayWidth,
          height: displayHeight,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: AppRadius.circular(10),
            border: Border.fromBorderSide(
              ThemeRegistry.active.borders.cardBorder,
            ),
          ),
          child: ClipRRect(
            borderRadius: AppRadius.circular(9),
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
