// test/pose_matcher_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:framgo/pose/pose_matcher.dart';

void main() {
  group('PoseMatcher - Half Body (portrait_half)', () {
    test('returns high score (>= 0.8) for well-aligned centered pose', () {
      const pose = DetectedPose(
        nose: PosePoint(x: 0.5, y: 0.33),
        leftShoulder: PosePoint(x: 0.38, y: 0.48),
        rightShoulder: PosePoint(x: 0.62, y: 0.48),
      );

      final score = PoseMatcher.calculateScore(
        templateId: 'portrait_half',
        pose: pose,
      );
      expect(score, greaterThanOrEqualTo(0.8));
    });

    test('returns lower score when subject is off-center', () {
      const pose = DetectedPose(
        nose: PosePoint(x: 0.2, y: 0.33),
        leftShoulder: PosePoint(x: 0.1, y: 0.48),
        rightShoulder: PosePoint(x: 0.3, y: 0.48),
      );

      final score = PoseMatcher.calculateScore(
        templateId: 'portrait_half',
        pose: pose,
      );
      expect(score, lessThan(0.6));
    });

    test('returns 0.0 when key landmarks are missing', () {
      const pose = DetectedPose(nose: PosePoint(x: 0.5, y: 0.33));

      final score = PoseMatcher.calculateScore(
        templateId: 'portrait_half',
        pose: pose,
      );
      expect(score, equals(0.0));
    });
  });

  group('PoseMatcher - Full Body (full_body)', () {
    test('returns high score (>= 0.8) for ideal full-body framing', () {
      const pose = DetectedPose(
        nose: PosePoint(x: 0.5, y: 0.24),
        leftAnkle: PosePoint(x: 0.45, y: 0.84),
        rightAnkle: PosePoint(x: 0.55, y: 0.84),
      );

      final score = PoseMatcher.calculateScore(
        templateId: 'full_body',
        pose: pose,
      );
      expect(score, greaterThanOrEqualTo(0.8));
    });

    test('returns 0.0 when ankles are missing', () {
      const pose = DetectedPose(nose: PosePoint(x: 0.5, y: 0.24));

      final score = PoseMatcher.calculateScore(
        templateId: 'full_body',
        pose: pose,
      );
      expect(score, equals(0.0));
    });
  });

  group('PoseMatcher - Helpers', () {
    test('smoothScore blends previous and current values', () {
      final smoothed = PoseMatcher.smoothScore(0.4, 0.8, alpha: 0.25);
      expect(smoothed, closeTo(0.5, 0.001));
    });

    test('returns 0.0 for non-pose templates', () {
      const pose = DetectedPose(nose: PosePoint(x: 0.5, y: 0.5));
      final score = PoseMatcher.calculateScore(
        templateId: 'rule_of_thirds',
        pose: pose,
      );
      expect(score, equals(0.0));
    });
  });
}
