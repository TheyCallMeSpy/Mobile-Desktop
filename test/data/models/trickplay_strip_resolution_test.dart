import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/data/models/trickplay_info.dart';
import 'package:moonfin/data/models/trickplay_strip_resolution.dart';

void main() {
  const totalDuration = Duration(minutes: 10);
  const stepMs = 30000;

  group('TrickplayStripResolver.resolve', () {
    test('returns 5 slots indexed -2..2 with slot 0 centered', () {
      final slots = TrickplayStripResolver.resolve(
        fakeTimelinePosition: const Duration(minutes: 5),
        totalDuration: totalDuration,
        stepMs: stepMs,
      );
      expect(slots.map((s) => s.slotIndex), [-2, -1, 0, 1, 2]);
      expect(slots[2].targetPosition, const Duration(minutes: 5));
      expect(slots[2].inRange, isTrue);
    });

    test('edge slots near the start of media go out of range', () {
      final slots = TrickplayStripResolver.resolve(
        fakeTimelinePosition: const Duration(seconds: 15),
        totalDuration: totalDuration,
        stepMs: stepMs,
      );
      // -2 -> -45s, -1 -> -15s: both before zero.
      expect(slots[0].inRange, isFalse);
      expect(slots[0].targetPosition, isNull);
      expect(slots[1].inRange, isFalse);
      // Center and forward slots stay in range.
      expect(slots[2].inRange, isTrue);
      expect(slots[3].inRange, isTrue);
      expect(slots[4].inRange, isTrue);
    });

    test('edge slots near the end of media go out of range', () {
      final nearEnd = totalDuration - const Duration(seconds: 15);
      final slots = TrickplayStripResolver.resolve(
        fakeTimelinePosition: nearEnd,
        totalDuration: totalDuration,
        stepMs: stepMs,
      );
      expect(slots[0].inRange, isTrue);
      expect(slots[1].inRange, isTrue);
      expect(slots[2].inRange, isTrue);
      // +30s and +60s from 9:45 overshoot the 10:00 total.
      expect(slots[3].inRange, isFalse);
      expect(slots[3].targetPosition, isNull);
      expect(slots[4].inRange, isFalse);
    });

    test('adjacent slots can span two different sprite sheets', () {
      // 200s/sheet (5x4 grid, 10s interval); step 150s so slot -1 and slot 0
      // straddle the sheet boundary at 200s.
      const info = TrickplayInfo(
        width: 100,
        height: 60,
        tileWidth: 5,
        tileHeight: 4,
        interval: 10000,
      );
      final slots = TrickplayStripResolver.resolve(
        fakeTimelinePosition: const Duration(seconds: 220),
        totalDuration: const Duration(seconds: 600),
        stepMs: 150000,
        slotCount: 3,
      );
      final left = info.resolveTile(slots[0].targetPosition!); // 70s -> sheet 0
      final center = info.resolveTile(slots[1].targetPosition!); // 220s -> sheet 1
      expect(left.imageIndex, 0);
      expect(center.imageIndex, 1);
    });

    test('asymmetric highlightIndex spawns more slots on one side', () {
      // Highlighted tile near the left edge of the screen: 1 slot fits to
      // its left, 4 fit to its right.
      final slots = TrickplayStripResolver.resolve(
        fakeTimelinePosition: const Duration(minutes: 5),
        totalDuration: totalDuration,
        stepMs: stepMs,
        slotCount: 6,
        highlightIndex: 1,
      );
      expect(slots.map((s) => s.slotIndex), [-1, 0, 1, 2, 3, 4]);
      expect(slots[1].targetPosition, const Duration(minutes: 5));
    });

    test('highlightIndex is clamped into range rather than throwing', () {
      final slots = TrickplayStripResolver.resolve(
        fakeTimelinePosition: const Duration(minutes: 5),
        totalDuration: totalDuration,
        stepMs: stepMs,
        slotCount: 5,
        highlightIndex: 99,
      );
      expect(slots.map((s) => s.slotIndex), [-4, -3, -2, -1, 0]);
      expect(slots[4].targetPosition, const Duration(minutes: 5));
    });

    test(
      'slotIndex (the widget key) stays stable across a continuous drag '
      'while targetPosition does not - two resolves a few ms apart, same '
      'slotCount/highlightIndex, should be keyable without churn',
      () {
        final before = TrickplayStripResolver.resolve(
          fakeTimelinePosition: const Duration(minutes: 5),
          totalDuration: totalDuration,
          stepMs: stepMs,
        );
        // Simulates the next pointer-move sample of a drag: the position
        // ticks forward by a small amount, well under one stepMs, so the
        // slot grid (slotCount/highlightIndex) doesn't reshuffle.
        final after = TrickplayStripResolver.resolve(
          fakeTimelinePosition: const Duration(
            milliseconds: 5 * 60 * 1000 + 16,
          ),
          totalDuration: totalDuration,
          stepMs: stepMs,
        );
        // The key that should be used (slotIndex) is identical frame to
        // frame - Flutter can match old elements to new ones by key and
        // update their content in place, no teardown/rebuild.
        expect(
          after.map((s) => s.slotIndex),
          before.map((s) => s.slotIndex),
        );
        // The key that was previously (incorrectly) used - absolute
        // target position - differs for every single slot despite nothing
        // structurally changing, which is exactly what caused every
        // element to be torn down and reinflated on nearly every frame of
        // a drag.
        for (var i = 0; i < before.length; i++) {
          expect(
            after[i].targetPosition!.inMilliseconds,
            isNot(before[i].targetPosition!.inMilliseconds),
          );
        }
      },
    );
  });
}
