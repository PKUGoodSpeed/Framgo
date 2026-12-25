import 'package:flutter/material.dart';
import 'models/guide_template.dart';
import 'overlay/composition_guide_painter.dart';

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
  double _matchScore = 0.45; // Simulated alignment score (0.0 - 1.0)

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final loaded = await GuideTemplate.loadDefaults();
    if (!mounted) return;
    setState(() {
      _templates = loaded;
    });
  }

  Color _getGuideColor(double score) {
    if (score >= 0.8) return const Color(0xFF00E676); // Green: aligned
    if (score >= 0.55) return const Color(0xFFFFD600); // Yellow: close
    return const Color(0xFFFF5252); // Red: misaligned
  }

  String _getStatusText(double score) {
    final pct = (score * 100).round();
    if (score >= 0.8) return 'Aligned ($pct%) · Ready to shoot';
    if (score >= 0.55) return 'Almost there ($pct%) · Adjust slightly';
    return 'Misaligned ($pct%) · Reposition';
  }

  @override
  Widget build(BuildContext context) {
    if (_templates.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final current = _templates[_selectedIndex];
    final guideColor = _getGuideColor(_matchScore);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background: simulated camera preview
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1F2937), Color(0xFF111827)],
              ),
            ),
          ),

          // Middle layer: dashed composition guide overlay
          IgnorePointer(
            child: CustomPaint(
              painter: CompositionGuidePainter(
                template: current,
                color: guideColor,
              ),
            ),
          ),

          // Top bar: alignment status and template description
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: guideColor.withValues(alpha: 0.2),
                        border: Border.all(color: guideColor, width: 1.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getStatusText(_matchScore),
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
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom controls
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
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
                  // Simulated match score slider
                  Row(
                    children: [
                      const Text(
                        'Match Score',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Expanded(
                        child: Slider(
                          value: _matchScore,
                          activeColor: guideColor,
                          onChanged: (v) => setState(() => _matchScore = v),
                        ),
                      ),
                    ],
                  ),
                  // Template selector chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_templates.length, (idx) {
                      final t = _templates[idx];
                      final selected = idx == _selectedIndex;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ChoiceChip(
                          label: Text(t.name),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedIndex = idx);
                          },
                          selectedColor: guideColor.withValues(alpha: 0.35),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                            fontWeight:
                                selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  // Shutter button
                  GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _matchScore >= 0.8
                                ? 'Great framing (${(_matchScore * 100).round()}%)! Photo captured.'
                                : 'Captured manually (${(_matchScore * 100).round()}% match).',
                          ),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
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
      ),
    );
  }
}
