// lib/pose/pose_matcher.dart
import 'dart:math';

/// Normalized 2D landmark point (0.0 to 1.0 relative to camera preview).
class PosePoint {
  final double x;
  final double y;
  final double likelihood;

  const PosePoint({
    required this.x,
    required this.y,
    this.likelihood = 1.0,
  });
}

/// Subset of key landmarks needed for framing evaluation.
class DetectedPose {
  final PosePoint? nose;
  final PosePoint? leftShoulder;
  final PosePoint? rightShoulder;
  final PosePoint? leftAnkle;
  final PosePoint? rightAnkle;

  const DetectedPose({
    this.nose,
    this.leftShoulder,
    this.rightShoulder,
    this.leftAnkle,
    this.rightAnkle,
  });
}

/// Computes a real-time alignment score (0.0 - 1.0) between a detected pose
/// and the active composition template.
class PoseMatcher {
  static double calculateScore({
    required String templateId,
    required DetectedPose pose,
  }) {
    switch (templateId) {
      case 'portrait_half':
        return _scoreHalfBody(pose);
      case 'full_body':
        return _scoreFullBody(pose);
      default:
        // Placeholder for non-pose templates (e.g., rule_of_thirds)
        return 0.0;
    }
  }

  static double _scoreHalfBody(DetectedPose pose) {
    if (pose.nose == null ||
        pose.leftShoulder == null ||
        pose.rightShoulder == null) {
      return 0.0;
    }

    // 1. Horizontal centering of shoulders (target cx = 0.5)
    final shoulderCenterX = (pose.leftShoulder!.x + pose.rightShoulder!.x) / 2;
    final centerError = (shoulderCenterX - 0.5).abs();
    final centerScore = (1.0 - centerError / 0.25).clamp(0.0, 1.0);

    // 2. Nose vertical position near upper third (target y = 0.33)
    final noseYError = (pose.nose!.y - 0.33).abs();
    final headroomScore = (1.0 - noseYError / 0.20).clamp(0.0, 1.0);

    // 3. Shoulder tilt (keep shoulders roughly level)
    final shoulderTilt = (pose.leftShoulder!.y - pose.rightShoulder!.y).abs();
    final levelScore = (1.0 - shoulderTilt / 0.15).clamp(0.0, 1.0);

    return (centerScore * 0.45 + headroomScore * 0.40 + levelScore * 0.15)
        .clamp(0.0, 1.0);
  }

  static double _scoreFullBody(DetectedPose pose) {
    if (pose.nose == null ||
        (pose.leftAnkle == null && pose.rightAnkle == null)) {
      return 0.0;
    }

    // Average visible ankle Y position (target baseline = 0.84)
    final ankleY = (pose.leftAnkle != null && pose.rightAnkle != null)
        ? (pose.leftAnkle!.y + pose.rightAnkle!.y) / 2
        : (pose.leftAnkle?.y ?? pose.rightAnkle!.y);

    final bottomError = (ankleY - 0.84).abs();
    final bottomScore = (1.0 - bottomError / 0.18).clamp(0.0, 1.0);

    // Nose vertical position (target y ~ 0.24 for full body with headroom)
    final topError = (pose.nose!.y - 0.24).abs();
    final topScore = (1.0 - topError / 0.18).clamp(0.0, 1.0);

    // Horizontal centering
    final centerError = (pose.nose!.x - 0.5).abs();
    final centerScore = (1.0 - centerError / 0.25).clamp(0.0, 1.0);

    return (bottomScore * 0.40 + topScore * 0.35 + centerScore * 0.25)
        .clamp(0.0, 1.0);
  }

  /// Helper to smooth jitter between consecutive camera frames.
  static double smoothScore(double previous, double current,
      {double alpha = 0.25}) {
    return max(0.0, min(1.0, previous * (1 - alpha) + current * alpha));
  }
}
