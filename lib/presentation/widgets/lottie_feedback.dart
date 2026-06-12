import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Supported types of interactive feedback loops in Vidya
enum LottieFeedbackType {
  listening,
  thinking,
  success,
  error,
}

/// LottieFeedback encapsulates the Lottie animation layer.
/// Integrates a robust fallback custom vector graphic system to prevent
/// runtime asset-loading failures during local development.
class LottieFeedback extends StatelessWidget {
  final LottieFeedbackType type;
  final double width;
  final double height;
  final bool repeat;

  const LottieFeedback({
    super.key,
    required this.type,
    this.width = 80.0,
    this.height = 80.0,
    this.repeat = true,
  });

  String get _assetPath {
    switch (type) {
      case LottieFeedbackType.listening:
        return 'assets/lottie/listening.json';
      case LottieFeedbackType.thinking:
        return 'assets/lottie/thinking.json';
      case LottieFeedbackType.success:
        return 'assets/lottie/success.json';
      case LottieFeedbackType.error:
        return 'assets/lottie/error.json';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Lottie.asset(
        _assetPath,
        repeat: repeat,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          // Graceful fallback when local JSON assets are not bundled yet
          return _buildVectorFallback();
        },
      ),
    );
  }

  /// Builds a beautiful HSL-themed vector fallback representation
  Widget _buildVectorFallback() {
    IconData icon;
    Color color;

    switch (type) {
      case LottieFeedbackType.listening:
        icon = Icons.mic;
        color = const Color(0xFF06B6D4); // Cyan
        break;
      case LottieFeedbackType.thinking:
        icon = Icons.psychology;
        color = const Color(0xFF3B82F6); // Blue
        break;
      case LottieFeedbackType.success:
        icon = Icons.check_circle_outline;
        color = const Color(0xFF10B981); // Green
        break;
      case LottieFeedbackType.error:
        icon = Icons.error_outline;
        color = const Color(0xFFEF4444); // Red
        break;
    }

    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutSine,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: child,
          );
        },
        child: Container(
          width: width * 0.9,
          height: height * 0.9,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.05),
                blurRadius: 10,
                spreadRadius: 2,
              )
            ],
          ),
          child: Icon(
            icon,
            color: color,
            size: width * 0.45,
          ),
        ),
      ),
    );
  }
}
