// lib/main.dart
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'models/guide_template.dart';
import 'overlay/composition_guide_painter.dart';
import 'pose/pose_matcher.dart';

void main() {
  runApp(const FramgoApp());
}

class FramgoApp extends StatelessWidget {
  const FramgoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Framgo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const CameraGuidePage(),
    );
  }
}

class CameraGuidePage extends StatefulWidget {
  const CameraGuidePage({super.key});

  @override
  State<CameraGuidePage> createState() => _CameraGuidePageState();
}

class _CameraGuidePageState extends State<CameraGuidePage> {
  List<GuideTemplate> _templates = [];
  int _selectedIndex = 0;

  // Normalized draggable subject center (simulating ML Kit live subject position)
  double _subjectX = 0.25;
  double _subjectY = 0.42;
  double _matchScore = 0.0;

  // Right-side utility toolbar states
  bool _showThirdsGrid = false;
  double _guideOpacity = 0.9;
  bool _showOpacitySlider = false;
  bool _autoShutterEnabled = false;

  // Auto-shutter countdown state
  Timer? _countdownTimer;
  int _countdown = 0;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTemplates() async {
    final loaded = await GuideTemplate.loadDefaults();
    if (!mounted) return;
    setState(() {
      _templates = loaded;
      _recalculateScore();
    });
  }

  bool _isPortraitTemplate(GuideTemplate template) {
    return template.category == 'portrait';
  }

  void _recalculateScore() {
    if (_templates.isEmpty) return;
    final template = _templates[_selectedIndex];
    if (!_isPortraitTemplate(template)) {
      _matchScore = 0.0;
      _cancelCountdown();
      return;
    }

    final isFullStyle =
        template.id == 'full_body' || template.id == 'low_angle';
    final simulatedPose = isFullStyle
        ? DetectedPose(
            nose: PosePoint(x: _subjectX, y: _subjectY - 0.18),
            leftShoulder:
                PosePoint(x: _subjectX - 0.07, y: _subjectY - 0.08),
            rightShoulder:
                PosePoint(x: _subjectX + 0.07, y: _subjectY - 0.08),
            leftAnkle: PosePoint(x: _subjectX - 0.05, y: _subjectY + 0.34),
            rightAnkle: PosePoint(x: _subjectX + 0.05, y: _subjectY + 0.34),
          )
        : DetectedPose(
            nose: PosePoint(x: _subjectX, y: _subjectY - 0.09),
            leftShoulder:
                PosePoint(x: _subjectX - 0.12, y: _subjectY + 0.06),
            rightShoulder:
                PosePoint(x: _subjectX + 0.12, y: _subjectY + 0.06),
          );

    final scoringId =
        template.id == 'low_angle' ? 'full_body' : template.id;
    final rawScore = PoseMatcher.calculateScore(
      templateId: scoringId,
      pose: simulatedPose,
    );
    _matchScore = PoseMatcher.smoothScore(_matchScore, rawScore, alpha: 0.45);

    _updateAutoShutterState();
  }

  void _updateAutoShutterState() {
    if (!_autoShutterEnabled || _matchScore < 0.8) {
      _cancelCountdown();
      return;
    }
    if (_countdownTimer != null) return; // Countdown already running

    _countdown = 3;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_countdown > 1) {
          _countdown -= 1;
        } else {
          timer.cancel();
          _countdownTimer = null;
          _countdown = 0;
          _triggerCapture(isAuto: true);
        }
      });
    });
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _countdown = 0;
  }

  void _triggerCapture({bool isAuto = false}) {
    if (_templates.isEmpty) return;
    final current = _templates[_selectedIndex];
    final isPortrait = _isPortraitTemplate(current);
    final message = isAuto
        ? 'Auto-captured (${(_matchScore * 100).round()}% aligned)!'
        : !isPortrait
            ? '${current.name} photo captured.'
            : _matchScore >= 0.8
                ? 'Great framing (${(_matchScore * 100).round()}%)! Photo captured.'
                : 'Captured manually (${(_matchScore * 100).round()}% match).';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Color _getGuideColor(double score) {
    if (score >= 0.8) return const Color(0xFF00E676); // Green: aligned
    if (score >= 0.55) return const Color(0xFFFFD600); // Yellow: close
    return const Color(0xFFFF5252); // Red: misaligned
  }

  String _getStatusText(double score, GuideTemplate template) {
    if (!_isPortraitTemplate(template)) {
      return '${template.name} Guide Active';
    }
    final pct = (score * 100).round();
    if (_countdown > 0) return 'Aligned ($pct%) · Shooting in $_countdown...';
    if (score >= 0.8) return 'Aligned ($pct%) · Ready to shoot';
    if (score >= 0.55) return 'Almost there ($pct%) · Adjust slightly';
    return 'Misaligned ($pct%) · Drag subject into guide';
  }

  Widget _buildToolButton({
    required IconData icon,
    required String tooltip,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? const Color(0xFF00E676).withValues(alpha: 0.25)
            : Colors.black.withValues(alpha: 0.45),
        shape: CircleBorder(
          side: BorderSide(
            color: active ? const Color(0xFF00E676) : Colors.white24,
            width: 1.2,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              icon,
              size: 20,
              color: active ? const Color(0xFF00E676) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_templates.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final current = _templates[_selectedIndex];
    final isPortrait = _isPortraitTemplate(current);
    final guideColor =
        isPortrait ? _getGuideColor(_matchScore) : Colors.white70;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Background: simulated camera preview
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1F2937), Color(0xFF111827)],
                  ),
                ),
              ),

              // 2. Draggable mock subject (for portrait pose templates)
              if (isPortrait)
                Positioned(
                  left: _subjectX * width - 28,
                  top: _subjectY * height - 28,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        _subjectX = ((_subjectX * width + details.delta.dx) /
                                width)
                            .clamp(0.1, 0.9);
                        _subjectY = ((_subjectY * height + details.delta.dy) /
                                height)
                            .clamp(0.15, 0.8);
                        _recalculateScore();
                      });
                    },
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: guideColor.withValues(alpha: 0.25),
                        border: Border.all(color: guideColor, width: 2),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),

              // 3. Composition guide overlay
              IgnorePointer(
                child: CustomPaint(
                  painter: CompositionGuidePainter(
                    template: current,
                    color: guideColor,
                    opacity: _guideOpacity,
                    showThirdsGrid: _showThirdsGrid,
                  ),
                ),
              ),

              // 4. Auto-shutter countdown overlay
              if (_countdown > 0)
                IgnorePointer(
                  child: Center(
                    child: Text(
                      '$_countdown',
                      style: TextStyle(
                        fontSize: 96,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00E676).withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),

              // 5. Top status badge
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: guideColor.withValues(alpha: 0.2),
                            border: Border.all(color: guideColor, width: 1.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _getStatusText(_matchScore, current),
                            style: TextStyle(
                              color: guideColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.description,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 6. Top-right utility toolbar
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 72, right: 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildToolButton(
                          icon: Icons.grid_3x3,
                          tooltip: 'Toggle Thirds Grid',
                          active: _showThirdsGrid,
                          onTap: () => setState(
                              () => _showThirdsGrid = !_showThirdsGrid),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_showOpacitySlider)
                              Container(
                                width: 130,
                                margin: const EdgeInsets.only(right: 8),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Slider(
                                  min: 0.2,
                                  max: 1.0,
                                  value: _guideOpacity,
                                  activeColor: guideColor,
                                  onChanged: (v) =>
                                      setState(() => _guideOpacity = v),
                                ),
                              ),
                            _buildToolButton(
                              icon: Icons.opacity,
                              tooltip: 'Guide Opacity',
                              active: _showOpacitySlider,
                              onTap: () => setState(() =>
                                  _showOpacitySlider = !_showOpacitySlider),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildToolButton(
                          icon: Icons.timer,
                          tooltip: 'Auto-Shutter (3s when aligned)',
                          active: _autoShutterEnabled,
                          onTap: () => setState(() {
                            _autoShutterEnabled = !_autoShutterEnabled;
                            _updateAutoShutterState();
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 7. Bottom controls
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.88),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Horizontally scrollable template selector chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_templates.length, (idx) {
                            final t = _templates[idx];
                            final selected = idx == _selectedIndex;
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: ChoiceChip(
                                label: Text(t.name),
                                selected: selected,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedIndex = idx;
                                    _recalculateScore();
                                  });
                                },
                                selectedColor:
                                    guideColor.withValues(alpha: 0.35),
                                labelStyle: TextStyle(
                                  color:
                                      selected ? Colors.white : Colors.white70,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Shutter button
                      GestureDetector(
                        onTap: () => _triggerCapture(isAuto: false),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: guideColor, width: 4),
                          ),
                          child: Center(
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
