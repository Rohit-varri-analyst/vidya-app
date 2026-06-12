/// Lesson structures the offline study materials.
/// Utilizes markdown descriptions and SVG vector paths to keep storage sizes under 5KB.
class Lesson {
  final String id;
  final String title;
  final String category;
  final String textContent;
  final List<String> vectorPaths;

  Lesson({
    required this.id,
    required this.title,
    required this.category,
    required this.textContent,
    required this.vectorPaths,
  });

  /// Factory template creating lesson models from raw storage maps
  factory Lesson.fromMap(Map<String, dynamic> map) {
    return Lesson(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? '',
      textContent: map['textContent'] as String? ?? '',
      vectorPaths: List<String>.from(map['vectorPaths'] as List? ?? []),
    );
  }

  /// Maps lesson models into serializable formats for local caching
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'textContent': textContent,
      'vectorPaths': vectorPaths,
    };
  }
}
