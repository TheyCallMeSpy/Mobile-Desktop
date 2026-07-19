import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:moonfin_design/moonfin_design.dart';

import '../../data/models/trickplay_preview_layout.dart';
import '../../data/models/trickplay_strip_resolution.dart';
import '../../l10n/app_localizations.dart';
import '../../preference/preference_constants.dart';
import '../../preference/user_preferences.dart';
import 'playback/trickplay.dart';

/// Live preview of the Trickplay settings, mirroring [SubtitlePreview]'s
/// pattern - fully self-contained fake data (no [TrickplayInfo]/network/
/// playback state needed), so a setting change is visible immediately
/// without leaving the settings screen.
///
/// Mirrors the real player's layout, not just its math: a 16:9 video frame
/// with the fake seekbar at its bottom edge and the preview popping up just
/// above it, using the same shared [TrickplayPreviewLayout] math as the
/// real player so this matches what scrubbing actually looks like.
class TrickplaySettingsPreview extends StatefulWidget {
  const TrickplaySettingsPreview({super.key});

  @override
  State<TrickplaySettingsPreview> createState() =>
      _TrickplaySettingsPreviewState();
}

class _TrickplaySettingsPreviewState extends State<TrickplaySettingsPreview> {
  // Hour-long placeholder (not a short one) so every wing slot has room for
  // real content regardless of Skip Forward Length; [_positionMs] starts at
  // the midpoint to keep that room symmetric on both sides.
  static const _fakeDurationMsInt = 3600000; // 60:00
  static const _fakeDurationMs = 3600000.0;
  static const _sliderInset = 8.0;
  static const _sliderReservedHeight = 28.0;
  static const _frameTopMargin = 6.0;

  final UserPreferences _prefs = GetIt.instance<UserPreferences>();
  double _positionMs = _fakeDurationMs * 0.5;

  late final FocusNode _sliderOuterFocusNode;
  late final FocusNode _sliderInternalFocusNode;

  @override
  void initState() {
    super.initState();
    _prefs.addListener(_onPrefsChanged);
    _sliderOuterFocusNode = FocusNode(debugLabel: 'TrickplayPreviewSlider');
    // Blocks the Slider itself from taking focus/consuming arrow keys -
    // otherwise a D-pad user couldn't leave it via up/down. See _onSliderKeyEvent.
    _sliderInternalFocusNode = FocusNode(
      debugLabel: 'TrickplayPreviewSliderInner',
      canRequestFocus: false,
      skipTraversal: true,
    );
  }

  @override
  void dispose() {
    _prefs.removeListener(_onPrefsChanged);
    _sliderOuterFocusNode.dispose();
    _sliderInternalFocusNode.dispose();
    super.dispose();
  }

  void _onPrefsChanged() {
    if (mounted) setState(() {});
  }

  // Same source the real player's strip uses (see _buildTrickplayPreviewArea's
  // stepMs), so this preview shows the right filmstrip cadence.
  int get _fakeStepMs =>
      math.max(_prefs.get(UserPreferences.skipForwardLength), 1);

  KeyEventResult _onSliderKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
        node.previousFocus();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowDown:
        node.nextFocus();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowLeft:
        setState(
          () => _positionMs = (_positionMs - _fakeStepMs).clamp(
            0.0,
            _fakeDurationMs,
          ),
        );
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowRight:
        setState(
          () => _positionMs = (_positionMs + _fakeStepMs).clamp(
            0.0,
            _fakeDurationMs,
          ),
        );
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = _prefs.get(UserPreferences.trickPlayMode);
    if (mode == TrickplayMode.disabled) return const SizedBox.shrink();
    final scalePercent = _prefs.get(
      UserPreferences.trickPlayPreviewScalePercent,
    );
    final verticalPositionPercent = _prefs.get(
      UserPreferences.trickPlayVerticalPositionPercent,
    );
    final followScrub = _prefs.get(
      UserPreferences.trickPlayFollowScrubPosition,
    );
    final position = Duration(milliseconds: _positionMs.round());

    // Long/short swap keeps the frame landscape-shaped even in portrait.
    // Clamped to a believable video range (up to 21:9), not the raw screen
    // ratio - on an ultrawide monitor that would squash this small panel's
    // frame down to a sliver too short for the Preview Size slider to show
    // anything.
    final screenSize = MediaQuery.sizeOf(context);
    final longSide = math.max(screenSize.width, screenSize.height);
    final shortSide = math.min(screenSize.width, screenSize.height);
    final rawAspectRatio = shortSide > 0 ? longSide / shortSide : 16 / 9;
    final deviceAspectRatio = rawAspectRatio.clamp(16 / 9, 21 / 9);

    // No card/background of its own, unlike SubtitlePreview - this lives
    // inside the shared Trick Play adaptiveListSection card instead.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: deviceAspectRatio,
            child: ClipRRect(
              borderRadius: AppRadius.circular(8),
              child: LayoutBuilder(
                builder: (context, videoConstraints) {
                  final videoWidth = videoConstraints.maxWidth;
                  final videoHeight = videoConstraints.maxHeight;
                  final trackWidth = math.max(
                    videoWidth - _sliderInset * 2,
                    0.0,
                  );
                  final floorReserved =
                      _sliderReservedHeight + AppSpacing.spaceXs;
                  // Same resolveTileSize call the real player makes (see
                  // _buildTrickplayPreviewArea). No real tile exists here to
                  // read an aspect ratio from, so 9/16 is an assumption.
                  final tileSize = TrickplayPreviewLayout.resolveTileSize(
                    trackWidth: trackWidth,
                    scalePercent: scalePercent,
                    aspect: 9 / 16,
                    maxHeightBudget: math.max(
                      videoHeight - floorReserved - _frameTopMargin,
                      32.0,
                    ),
                  );
                  final tileWidth = tileSize.width;
                  final tileHeight = tileSize.height;
                  // hasLabel is always false here (no time label in this
                  // preview), but still goes through the shared
                  // resolvePreviewHeight so it can't drift from the real player.
                  final previewHeight = TrickplayPreviewLayout.resolvePreviewHeight(
                    tileHeight: tileHeight,
                    labelSpacing: AppSpacing.spaceXs,
                    hasLabel: false,
                  );
                  final mainTileLeft = TrickplayPreviewLayout.resolveSingleLeft(
                    positionMs: _positionMs,
                    durationMs: _fakeDurationMs,
                    trackWidth: trackWidth,
                    tileWidth: tileWidth,
                    followScrub: followScrub,
                  );
                  // 100% = tile at the top of this frame, mirroring the real
                  // player's 100% = top of the actual screen - same
                  // proportional position within each one's own canvas.
                  final maxTravel = math.max(
                    videoHeight -
                        floorReserved -
                        previewHeight -
                        _frameTopMargin,
                    0.0,
                  );
                  final verticalTravel =
                      TrickplayPreviewLayout.resolveVerticalTravel(
                        verticalPositionPercent,
                        maxTravel: maxTravel,
                      );

                  // Single mode is just a Strip with no wing slots (0/0),
                  // via the same shared Trickplay path the real player uses.
                  // overflowMargin accounts for the slider's _sliderInset -
                  // the frame's own ClipRRect, not a tighter one, is what
                  // actually cuts the overflow slot.
                  final stripLayout = mode == TrickplayMode.strip
                      ? TrickplayPreviewLayout.resolveStrip(
                          mainTileLeft: mainTileLeft,
                          trackWidth: trackWidth,
                          tileWidth: tileWidth,
                          spacing: AppSpacing.spaceXs,
                          overflowMargin: _sliderInset,
                        )
                      : TrickplayStripLayout(
                          leftCount: 0,
                          rightCount: 0,
                          leftOffset: mainTileLeft,
                        );
                  final leftOffset = stripLayout.leftOffset;
                  final resolvedSlots = TrickplayStripResolver.resolve(
                    fakeTimelinePosition: position,
                    totalDuration: const Duration(
                      milliseconds: _fakeDurationMsInt,
                    ),
                    stepMs: _fakeStepMs,
                    slotCount: stripLayout.slotCount,
                    highlightIndex: stripLayout.highlightIndex,
                  );
                  final slotsByIndex = {
                    for (final slot in resolvedSlots) slot.slotIndex: slot,
                  };
                  final previewTile =
                      mode == TrickplayMode.strip ||
                          mode == TrickplayMode.single
                      ? Trickplay(
                          leftCount: stripLayout.leftCount,
                          rightCount: stripLayout.rightCount,
                          tileWidth: tileWidth,
                          tileHeight: tileHeight,
                          content: (slotIndex) {
                            final target =
                                slotsByIndex[slotIndex]?.targetPosition;
                            return target == null
                                ? null
                                : _fakeTileContent(
                                    _fakeIndex(
                                      target.inMilliseconds.toDouble(),
                                    ),
                                  );
                          },
                        )
                      : null;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: AppColorScheme.scrim,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.play_arrow,
                          color: Colors.white.withValues(alpha: 0.4),
                          size: 36,
                        ),
                      ),
                      if (mode == TrickplayMode.full)
                        Positioned.fill(
                          child: Trickplay(
                            fillFrame: true,
                            // Same BoxFit as the real Full-mode cover
                            // (_buildTrickplayVideoCover), so this reflects
                            // Zoom Mode's actual letterboxing/cropping.
                            content: (_) => FittedBox(
                              fit: zoomModeToBoxFit(
                                _prefs.get(UserPreferences.playerZoomMode),
                              ),
                              child: SizedBox(
                                width: 160,
                                height: 90,
                                child: _fakeTileContent(
                                  _fakeIndex(_positionMs),
                                  large: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (previewTile != null)
                        Positioned(
                          left: _sliderInset,
                          bottom: floorReserved + verticalTravel,
                          height: previewHeight,
                          width: trackWidth,
                          // OverflowBox, not Align - wing tiles extend past
                          // the track width and get clipped by the frame's
                          // ClipRRect above; Align would squeeze them to fit.
                          child: OverflowBox(
                            minWidth: 0,
                            maxWidth: double.infinity,
                            alignment: Alignment.topLeft,
                            child: Transform.translate(
                              offset: Offset(leftOffset, 0),
                              child: previewTile,
                            ),
                          ),
                        ),
                      Positioned(
                        left: _sliderInset,
                        right: _sliderInset,
                        bottom: 0,
                        child: Focus(
                          focusNode: _sliderOuterFocusNode,
                          onKeyEvent: _onSliderKeyEvent,
                          // Same SliderThemeData as the real seekbar
                          // (_buildSeekbar), since this sits over the same
                          // dark video frame.
                          child: SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius:
                                    TrickplayPreviewLayout.seekThumbRadius,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 14,
                              ),
                              activeTrackColor: AppColorScheme.rangeProgress,
                              inactiveTrackColor: AppColorScheme.rangeTrack,
                              thumbColor: AppColorScheme.rangeThumb,
                              overlayColor: AppColorScheme.rangeThumb
                                  .withValues(alpha: 0.2),
                            ),
                            child: Slider(
                              focusNode: _sliderInternalFocusNode,
                              value: _positionMs.clamp(0.0, _fakeDurationMs),
                              max: _fakeDurationMs,
                              onChanged: (v) =>
                                  setState(() => _positionMs = v),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.spaceXs),
          Text(
            AppLocalizations.of(context).trickplaySettingsPreviewHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: AppTypography.fontSizeXs,
            ),
          ),
        ],
      ),
    );
  }

  int _fakeIndex(double ms) => (ms / _fakeStepMs).round();

  // A colored box with its index as a number, standing in for a real
  // trickplay thumbnail. Chrome (border/rounding/highlight) is Trickplay's job.
  Widget _fakeTileContent(int index, {bool large = false}) {
    return Container(
      color: Colors.primaries[index.abs() % Colors.primaries.length].shade400,
      alignment: Alignment.center,
      child: Text(
        '$index',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: large ? AppTypography.fontSizeLg : AppTypography.fontSizeSm,
        ),
      ),
    );
  }
}
