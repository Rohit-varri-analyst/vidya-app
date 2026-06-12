import 'package:flutter/material.dart';

/// Vidya Core Architectural Constants & Hardware Caps
class VidyaLimits {
  // Token Wallet Credit Rules (Monthly limits)
  static const int maxInputTokensPerMonth = 150000; // 1.5 Lakh input tokens
  static const int maxOutputTokensPerMonth = 300000; // 3.0 Lakh output tokens

  // Network Data Pack Brake Constraints
  static const int maxImagePayloadBytes = 25 * 1024; // 25KB budget limit
  static const double maxImageWidthPx = 800.0;
  static const double maxImageHeightPx = 800.0;

  // Chalk Drawing Stroke Configurations
  static const double mathStrokeWidth = 4.0;
  static const double scienceStrokeWidth = 3.5;
  static const double englishStrokeWidth = 3.0;
}

/// Vidya Sleek HSL-based color tokens and playful child-friendly custom palettes
class VidyaColors {
  // Base Palette using precise HSL mapping representation
  // Deep space dark background: HSL(222, 47%, 11%)
  static const Color background = Color(0xFF0F172A);
  
  // Slate/Card background: HSL(217, 33%, 17%)
  static const Color surface = Color(0xFF1E293B);

  // Vibrant Blue primary accent: HSL(217, 91%, 60%)
  static const Color primary = Color(0xFF3B82F6);

  // Glowing Cyan active accent: HSL(180, 100%, 50%)
  static const Color accent = Color(0xFF06B6D4);

  // Muted text slate: HSL(215, 20%, 65%)
  static const Color textMuted = Color(0xFF94A3B8);

  // Ultra-bright white/slate: HSL(210, 40%, 98%)
  static const Color textLight = Color(0xFFF8FAFC);

  // Warning/Error Red: HSL(0, 84%, 60%)
  static const Color error = Color(0xFFEF4444);

  // Token Dashboard Green: HSL(142, 71%, 45%)
  static const Color success = Color(0xFF10B981);

  // Organic Deep Classroom Charcoal Green for the Chalkboard Workspace
  static const Color chalkboardBacking = Color(0xFF1C2E24);

  // Global base background for preventing cognitive overload
  static const Color globalBaseBackground = Color(0xFFF8F9FA);

  // Brand colors centralized from dashboard
  static const Color brandPurple = Color(0xFF6200EE);
  static const Color neonGreen = Color(0xFF39FF14);
  static const Color skyBlue = Color(0xFF03A9F4);
  static const Color profileBg = Color(0xFFE0F7FA);
  static const Color profileBorder = Color(0xFF00ACC1);

  // Neon Vector Chalk Drawing colors
  static const Color chalkMath = Color(0xFF00FFFF);         // Electric Cyan
  static const Color chalkScience = Color(0xFFFF69B4);      // Neon Magenta/Hot Pink
  static const Color chalkEnglish = Color(0xFFFFF700);      // Vivid Lemon Yellow

  // Component Gradients for 2x2 Dashboard Portal Matrices
  static const LinearGradient mathPortalGradient = LinearGradient(
    colors: [Color(0xFFFF9100), Color(0xFFFF3D00)], // Sunset Orange
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient sciencePortalGradient = LinearGradient(
    colors: [Color(0xFF00B0FF), Color(0xFF2979FF)], // Ocean Blue
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient storyPortalGradient = LinearGradient(
    colors: [Color(0xFF880E4F), Color(0xFFE65100)], // Maroon to Saffron Traditional
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

