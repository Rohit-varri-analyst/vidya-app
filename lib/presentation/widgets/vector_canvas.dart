import 'package:flutter/material.dart';
import '../../core/constants/constants.dart';
import '../../core/utils/vector_parser.dart';

/// VectorCanvas takes a list of SVG path strings and draws them utilizing CustomPainter.
/// Integrates real-time Audio-Visual Canvas Alignment Sync using character index timestamps.
class VectorCanvas extends StatelessWidget {
  final List<String> pathsData;
  final Color strokeColor;
  final double strokeWidth;
  final PaintingStyle style;
  final int speechCharIndex; // Active character cursor position from TTS
  final String category;     // Subject category to select neon drawing core styling

  const VectorCanvas({
    super.key,
    required this.pathsData,
    this.strokeColor = Colors.white,
    this.strokeWidth = 2.5,
    this.style = PaintingStyle.stroke,
    this.speechCharIndex = 999999, // Default to drawing everything
    this.category = 'Mathematics',
  });

  @override
  Widget build(BuildContext context) {
    // Determine subject-specific Neon chalk drawing constants
    Color activeColor = strokeColor;
    double activeWidth = strokeWidth;

    if (category.toLowerCase().contains('math')) {
      activeColor = VidyaColors.chalkMath;
      activeWidth = VidyaLimits.mathStrokeWidth;
    } else if (category.toLowerCase().contains('science')) {
      activeColor = VidyaColors.chalkScience;
      activeWidth = VidyaLimits.scienceStrokeWidth;
    } else if (category.toLowerCase().contains('english') || 
               category.toLowerCase().contains('story') || 
               category.toLowerCase().contains('social')) {
      activeColor = VidyaColors.chalkEnglish;
      activeWidth = VidyaLimits.englishStrokeWidth;
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: _VectorPainter(
          pathsData: pathsData,
          strokeColor: activeColor,
          strokeWidth: activeWidth,
          style: style,
          speechCharIndex: speechCharIndex,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _VectorPainter extends CustomPainter {
  final List<String> pathsData;
  final Color strokeColor;
  final double strokeWidth;
  final PaintingStyle style;
  final int speechCharIndex;

  _VectorPainter({
    required this.pathsData,
    required this.strokeColor,
    required this.strokeWidth,
    required this.style,
    required this.speechCharIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Organic Deep Chalkboard backing background
    final bgPaint = Paint()..color = VidyaColors.chalkboardBacking;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Draw Matte Blackboard Overlay Shading
    final Rect rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final radialPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.03), // soft glow center
          Colors.black.withOpacity(0.18), // dark vignette edges
        ],
        center: Alignment.center,
        radius: 0.9,
      ).createShader(rect);
    canvas.drawRect(rect, radialPaint);

    // 3. Draw Chalk Residue Dust Particles (Matte texture)
    final dustPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 40; i++) {
      final x = (i * 23) % size.width;
      final y = (i * 41) % size.height;
      canvas.drawCircle(Offset(x, y), (i % 2 == 0) ? 1.0 : 0.5, dustPaint);
    }

    // 4. Paint Neon Vector Chalk Core Lines with Sync Stamps
    final Paint mainPaint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..style = style
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Pulse/glow layer for tactile neon aesthetic
    final Paint glowPaint = Paint()
      ..color = strokeColor.withOpacity(0.25)
      ..strokeWidth = strokeWidth * 2.0
      ..style = style
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final rawPathData in pathsData) {
      if (rawPathData.trim().isEmpty) continue;

      int syncCharIndex = 0;
      String cleanPathData = rawPathData;

      // Parse [char_index_sync_nodes:XX] stamp prefix if present
      if (rawPathData.startsWith('[char_index_sync_nodes:')) {
        final int closeBracket = rawPathData.indexOf(']');
        if (closeBracket != -1) {
          final String stampStr = rawPathData.substring(23, closeBracket);
          syncCharIndex = int.tryParse(stampStr) ?? 0;
          cleanPathData = rawPathData.substring(closeBracket + 1).trim();
        }
      }

      // AUDIO-VISUAL CANVAS ALIGNMENT SYNC Check:
      // If the current spoken cursor index has not reached the path's sync index, do not render it yet.
      if (speechCharIndex < syncCharIndex) {
        continue; // Future path: hide
      }

      // Frame Drop Compensation:
      // If speech cursor is way ahead of this path (obsolete node), skip individual coordinate metric animations,
      // and draw the full complete path instantly to force-match the spoken audio text cursor.
      try {
        final path = VectorParser.parseSvgPath(cleanPathData);
        
        // Render neon chalk lines
        canvas.drawPath(path, glowPaint);
        canvas.drawPath(path, mainPaint);
      } catch (_) {
        // Silently skip malformed segments to prevent rendering crashes
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VectorPainter oldDelegate) {
    return oldDelegate.pathsData != pathsData ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.style != style ||
        oldDelegate.speechCharIndex != speechCharIndex;
  }
}
