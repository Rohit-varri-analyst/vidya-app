import 'package:flutter/material.dart';

/// VectorParser parses SVG path command strings dynamically on the device.
class VectorParser {
  /// Transforms an SVG-like path string into a Flutter Path object.
  /// Supported commands: M, m (move), L, l (line), C, c (cubic Bezier), Q, q (quadratic Bezier), Z, z (close).
  static Path parseSvgPath(String pathData) {
    final Path path = Path();
    
    // Regular expression to extract command characters and floating point values
    final RegExp regExp = RegExp(r'([MmLlCcQqZz])|(-?\d*\.?\d+(?:[eE][-+]?\d+)?)');
    final Iterable<Match> matches = regExp.allMatches(pathData);
    
    final List<String> tokens = [];
    for (final Match match in matches) {
      tokens.add(match.group(0)!);
    }
    
    int index = 0;
    String lastCommand = '';
    
    double readNextDouble() {
      if (index >= tokens.length) return 0.0;
      final double? value = double.tryParse(tokens[index]);
      if (value == null) {
        throw FormatException('Expected coordinate number, found: ${tokens[index]}');
      }
      index++;
      return value;
    }
    
    while (index < tokens.length) {
      final String token = tokens[index];
      
      // Determine if token is a command or implicit numerical data
      if (RegExp(r'[MmLlCcQqZz]').hasMatch(token)) {
        lastCommand = token;
        index++;
      } else {
        // Implicit repeat of previous command
        if (lastCommand.isEmpty) {
          throw const FormatException('Coordinates provided without leading command.');
        }
      }
      
      switch (lastCommand) {
        case 'M':
          final x = readNextDouble();
          final y = readNextDouble();
          path.moveTo(x, y);
          break;
        case 'm':
          final dx = readNextDouble();
          final dy = readNextDouble();
          path.relativeMoveTo(dx, dy);
          break;
        case 'L':
          final x = readNextDouble();
          final y = readNextDouble();
          path.lineTo(x, y);
          break;
        case 'l':
          final dx = readNextDouble();
          final dy = readNextDouble();
          path.relativeLineTo(dx, dy);
          break;
        case 'C':
          final x1 = readNextDouble();
          final y1 = readNextDouble();
          final x2 = readNextDouble();
          final y2 = readNextDouble();
          final x = readNextDouble();
          final y = readNextDouble();
          path.cubicTo(x1, y1, x2, y2, x, y);
          break;
        case 'c':
          final dx1 = readNextDouble();
          final dy1 = readNextDouble();
          final dx2 = readNextDouble();
          final dy2 = readNextDouble();
          final dx = readNextDouble();
          final dy = readNextDouble();
          path.relativeCubicTo(dx1, dy1, dx2, dy2, dx, dy);
          break;
        case 'Q':
          final x1 = readNextDouble();
          final y1 = readNextDouble();
          final x = readNextDouble();
          final y = readNextDouble();
          path.quadraticBezierTo(x1, y1, x, y);
          break;
        case 'q':
          final dx1 = readNextDouble();
          final dy1 = readNextDouble();
          final dx = readNextDouble();
          final dy = readNextDouble();
          path.relativeQuadraticBezierTo(dx1, dy1, dx, dy);
          break;
        case 'Z':
        case 'z':
          path.close();
          break;
        default:
          index++;
          break;
      }
    }
    
    return path;
  }
}
