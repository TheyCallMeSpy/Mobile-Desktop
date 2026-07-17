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
  });
}
