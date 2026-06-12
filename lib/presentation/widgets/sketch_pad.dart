import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/constants/constants.dart';

/// SketchPad lets students paint freehand outlines on a canvas,
/// capturing points dynamically and exporting them into raw bytes.
class SketchPad extends StatefulWidget {
  final GlobalKey<SketchPadState> canvasKey;
  final Color strokeColor;
  final double strokeWidth;

  const SketchPad({
    required this.canvasKey,
    this.strokeColor = Colors.white,
    this.strokeWidth = 3.5,
  }) : super(key: canvasKey);

  @override
  State<SketchPad> createState() => SketchPadState();
}

class SketchPadState extends State<SketchPad> {
  final List<List<Offset>> _lines = [];
  List<Offset> _currentLine = [];

  /// Resets the drawing state
  void clear() {
    setState(() {
      _lines.clear();
      _currentLine.clear();
    });
  }

  /// Converts the canvas vector coordinates to white-background PNG bytes
  Future<Uint8List?> exportImageBytes() async {
    // Record canvas draws into a picture stream
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 400, 400));
    
    // Draw white background
    final bgPaint = Paint()..color = Colors.white;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 400, 400), bgPaint);

    final linePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final line in _lines) {
      for (int i = 0; i < line.length - 1; i++) {
        canvas.drawLine(line[i], line[i + 1], linePaint);
      }
    }
    
    for (int i = 0; i < _currentLine.length - 1; i++) {
      canvas.drawLine(_currentLine[i], _currentLine[i + 1], linePaint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(400, 400);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) {
        setState(() {
          _currentLine = [details.localPosition];
        });
      },
      onPanUpdate: (details) {
        setState(() {
          _currentLine.add(details.localPosition);
        });
      },
      onPanEnd: (details) {
        setState(() {
          _lines.add(List.from(_currentLine));
          _currentLine.clear();
        });
      },
      child: CustomPaint(
        painter: _SketchPainter(
          lines: _lines, 
          currentLine: _currentLine,
          strokeColor: widget.strokeColor,
          strokeWidth: widget.strokeWidth,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  final List<List<Offset>> lines;
  final List<Offset> currentLine;
  final Color strokeColor;
  final double strokeWidth;

  _SketchPainter({
    required this.lines,
    required this.currentLine,
    required this.strokeColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Organic Deep Chalkboard backing background
    final bgPaint = Paint()..color = VidyaColors.chalkboardBacking;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Draw Matte Blackboard Overlay Finish
    // We paint a soft radial light overlay to simulate a worn classroom chalkboard texture
    final Rect rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final radialPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.04), // soft bright middle
          Colors.black.withOpacity(0.15), // darker edges
        ],
        center: Alignment.center,
        radius: 0.8,
      ).createShader(rect);
    canvas.drawRect(rect, radialPaint);

    // 3. Draw Chalk Residue Dust Particles (Matte texture)
    final dustPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1.0;
    
    // Draw some fixed-pattern background chalk dust speckles using deterministic values
    for (int i = 0; i < 60; i++) {
      // Deterministic pseudo-random placements based on index
      final x = (i * 17) % size.width;
      final y = (i * 31) % size.height;
      final radius = (i % 3) == 0 ? 1.2 : 0.6;
      canvas.drawCircle(Offset(x, y), radius, dustPaint);
    }

    // 4. Draw Chalk Strokes with Neon Vectors
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Soft glowing underlay shadow for high-contrast neon vector effect
    final glowPaint = Paint()
      ..color = strokeColor.withOpacity(0.25)
      ..strokeWidth = strokeWidth * 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Draw previous lines
    for (final line in lines) {
      for (int i = 0; i < line.length - 1; i++) {
        canvas.drawLine(line[i], line[i + 1], glowPaint);
        canvas.drawLine(line[i], line[i + 1], paint);
      }
    }

    // Draw active drawing line
    for (int i = 0; i < currentLine.length - 1; i++) {
      canvas.drawLine(currentLine[i], currentLine[i + 1], glowPaint);
      canvas.drawLine(currentLine[i], currentLine[i + 1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SketchPainter oldDelegate) => true;
}
