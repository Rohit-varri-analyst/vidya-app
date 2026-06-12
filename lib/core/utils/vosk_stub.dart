class VoskFlutterPlugin {
  VoskFlutterPlugin._();
  static VoskFlutterPlugin instance() => VoskFlutterPlugin._();

  Future<Model> createModel(String path) async {
    throw UnimplementedError('Vosk is not supported on Web/Chrome.');
  }

  Future<Recognizer> createRecognizer({
    required Model model,
    required int sampleRate,
  }) async {
    throw UnimplementedError('Vosk is not supported on Web/Chrome.');
  }
}

class Model {
  final String path;
  Model(this.path);
}

class Recognizer {
  Future<String> getFinalResult() async {
    return '';
  }
}
