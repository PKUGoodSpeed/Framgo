import 'package:flutter/material.dart';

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

enum GuideTemplate {
  portraitCenter('半身人像'),
  fullBody('全身显高'),
  ruleOfThirds('三分风景');

  final String label;
  const GuideTemplate(this.label);
}

class CameraGuidePage extends StatefulWidget {
  const CameraGuidePage({super.key});

  @override
  State<CameraGuidePage> createState() => _CameraGuidePageState();
}

class _CameraGuidePageState extends State<CameraGuidePage> {
  GuideTemplate _selectedTemplate = GuideTemplate.portraitCenter;
  bool _isAligned = false; // 模拟实时对齐状态：false=红框，true=绿框

  @override
  Widget build(BuildContext context) {
    final Color guideColor =
        _isAligned ? const Color(0xFF00E676) : const Color(0xFFFF5252);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. 底层：模拟相机取景框（Phase 4 接入真机后替换为 CameraPreview）
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1F2937), Color(0xFF111827)],
              ),
            ),
            child: const Center(
              child: Text(
                '模拟相机取景画面\n（阶段二接入真机后自动切换为实时镜头）',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white24, fontSize: 14),
              ),
            ),
          ),

          // 2. 中层：透明虚线构图引导叠加层
          IgnorePointer(
            child: CustomPaint(
              painter: CompositionGuidePainter(
                template: _selectedTemplate,
                color: guideColor,
              ),
            ),
          ),

          // 3. 顶部状态栏：显示红/绿对齐提示
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: guideColor.withValues(alpha: 0.2),
                    border: Border.all(color: guideColor, width: 1.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _isAligned ? '已对齐 · 可以拍摄' : '未对齐 · 请调整角度',
                    style: TextStyle(
                      color: guideColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 4. 底部控制区：模板选择 + 模拟对齐开关 + 快门按钮
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 模板切换条
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: GuideTemplate.values.map((template) {
                      final selected = template == _selectedTemplate;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ChoiceChip(
                          label: Text(template.label),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _selectedTemplate = template);
                          },
                          selectedColor: guideColor.withValues(alpha: 0.35),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                            fontWeight:
                                selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // 操作栏：左侧模拟对齐开关，中间快门
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _isAligned = !_isAligned);
                        },
                        icon: Icon(
                          _isAligned ? Icons.check_circle : Icons.error_outline,
                          color: guideColor,
                        ),
                        label: Text(
                          _isAligned ? '切回未对齐' : '模拟已对齐',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _isAligned
                                    ? '完美构图！已触发拍摄'
                                    : '已手动拍摄（未完全对齐）',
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
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 110), // 保持快门居中
                    ],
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

/// 透明虚线构图引导绘制器
class CompositionGuidePainter extends CustomPainter {
  final GuideTemplate template;
  final Color color;

  CompositionGuidePainter({
    required this.template,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    switch (template) {
      case GuideTemplate.portraitCenter:
        // 头部椭圆虚线框
        final headRect = Rect.fromCenter(
          center: Offset(size.width * 0.5, size.height * 0.34),
          width: size.width * 0.28,
          height: size.width * 0.36,
        );
        _drawDashedOval(canvas, headRect, paint);

        // 肩部半身圆角框
        final bodyRect = Rect.fromCenter(
          center: Offset(size.width * 0.5, size.height * 0.62),
          width: size.width * 0.58,
          height: size.height * 0.30,
        );
        _drawDashedRect(canvas, bodyRect, paint);
        break;

      case GuideTemplate.fullBody:
        // 全身显高框（底边贴近底部留白）
        final fullRect = Rect.fromLTWH(
          size.width * 0.26,
          size.height * 0.20,
          size.width * 0.48,
          size.height * 0.62,
        );
        _drawDashedRect(canvas, fullRect, paint);
        // 脚部对齐基准线
        _drawDashedLine(
          canvas,
          Offset(size.width * 0.15, size.height * 0.82),
          Offset(size.width * 0.85, size.height * 0.82),
          paint,
        );
        break;

      case GuideTemplate.ruleOfThirds:
        // 三分法九宫格虚线
        for (int i = 1; i <= 2; i++) {
          final x = size.width * (i / 3);
          final y = size.height * (i / 3);
          _drawDashedLine(canvas, Offset(x, 0), Offset(x, size.height), paint);
          _drawDashedLine(canvas, Offset(0, y), Offset(size.width, y), paint);
        }
        break;
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dashWidth = 10;
    const double dashSpace = 6;
    final totalDistance = (p2 - p1).distance;
    final dx = (p2.dx - p1.dx) / totalDistance;
    final dy = (p2.dy - p1.dy) / totalDistance;

    double start = 0;
    while (start < totalDistance) {
      final end = (start + dashWidth).clamp(0.0, totalDistance);
      canvas.drawLine(
        Offset(p1.dx + dx * start, p1.dy + dy * start),
        Offset(p1.dx + dx * end, p1.dy + dy * end),
        paint,
      );
      start += dashWidth + dashSpace;
    }
  }

  void _drawDashedRect(Canvas canvas, Rect rect, Paint paint) {
    _drawDashedLine(canvas, rect.topLeft, rect.topRight, paint);
    _drawDashedLine(canvas, rect.topRight, rect.bottomRight, paint);
    _drawDashedLine(canvas, rect.bottomRight, rect.bottomLeft, paint);
    _drawDashedLine(canvas, rect.bottomLeft, rect.topLeft, paint);
  }

  void _drawDashedOval(Canvas canvas, Rect rect, Paint paint) {
    final path = Path()..addOval(rect);
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const double dashWidth = 10;
      const double dashSpace = 6;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CompositionGuidePainter oldDelegate) {
    return oldDelegate.template != template || oldDelegate.color != color;
  }
}
