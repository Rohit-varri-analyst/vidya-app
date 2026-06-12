import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/lesson.dart';

/// LessonRepository manages caching and loading of offline-first educational modules.
class LessonRepository {
  static const String _prefKey = 'vidya_offline_lessons';

  /// Retrieves local cached lessons.
  /// Automatically boots up standard geometry templates if cache is empty.
  Future<List<Lesson>> getOfflineLessons() async {
    final prefs = await SharedPreferences.getInstance();
    final String? rawData = prefs.getString(_prefKey);
    
    if (rawData == null) {
      final defaults = _getDefaultLessons();
      await saveLessons(defaults);
      return defaults;
    }

    try {
      final List<dynamic> list = jsonDecode(rawData) as List<dynamic>;
      return list.map((item) => Lesson.fromMap(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return _getDefaultLessons();
    }
  }

  /// Commits lesson modifications to the local cache
  Future<void> saveLessons(List<Lesson> lessons) async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(lessons.map((l) => l.toMap()).toList());
    await prefs.setString(_prefKey, data);
  }

  /// Bootstrap default geometry curriculum (compact data footprint under 5KB)
  List<Lesson> _getDefaultLessons() {
    return [
      Lesson(
        id: 'triangle_basics',
        title: 'Right Triangle Hypotenuse',
        category: 'Mathematics',
        textContent: 'In geometry, a right-angled triangle has one internal angle measuring 90 degrees. The side opposite to it is called the Hypotenuse, which represents the longest leg. You can compute it using Pythagoras: a² + b² = c².',
        vectorPaths: [
          'M 30 30 L 30 130 L 130 130 Z', // Triangle paths
          'M 30 115 L 45 115 L 45 130',    // Right-angle square markers
        ],
      ),
      Lesson(
        id: 'circle_area',
        title: 'Circle Circumference & Pi',
        category: 'Mathematics',
        textContent: 'A circle represents all points equidistant from a central anchor. The outer perimeter length is the Circumference (2πr), whereas the space covered inside is the Area (πr²). The constant π is approximately 3.14159.',
        vectorPaths: [
          'M 80 80 Q 120 80 120 120 Q 120 160 80 160 Q 40 160 40 120 Q 40 80 80 80 Z', // Circle path
          'M 80 120 L 120 120', // Radius marker segment
        ],
      ),
      Lesson(
        id: 'photosynthesis_basics',
        title: 'Photosynthesis Cycle',
        category: 'Science',
        textContent: 'Photosynthesis is how green plants make their own food. Plants absorb carbon dioxide from the air and water from the soil. Using sunlight trapped by green chlorophyll in leaves, they produce glucose for energy and release oxygen.',
        vectorPaths: [
          'M 100 140 L 100 60 L 70 80 M 100 70 L 130 90', // Plant stem & leaves outlines
          'M 40 30 Q 60 20 80 30 Q 90 50 70 70 Q 50 80 30 60 Z', // Sun energy outline
        ],
      ),
      Lesson(
        id: 'clever_monkey_story',
        title: 'The Clever Monkey',
        category: 'English / Stories',
        textContent: 'Once, a clever monkey lived on a berry tree near a river. A crocodile wanted the monkey\'s heart, so he invited him home. Mid-way, the crocodile revealed his plan. The monkey quickly lied: "I left my heart on the tree!" The crocodile swam back, and the monkey jumped to safety. Wit saves lives.',
        vectorPaths: [
          'M 50 140 Q 60 90 90 90 Q 110 90 120 140', // River hill/tree base outline
          'M 130 110 Q 150 120 170 110 L 160 130 Z', // Crocodile back contour
        ],
      ),
    ];
  }
}
