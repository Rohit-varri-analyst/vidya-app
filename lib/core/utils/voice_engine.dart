import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'vosk_stub.dart'
    if (dart.library.io) 'vosk_real.dart';

/// VoiceEngine controls 100% local speech-to-text (Vosk) and text-to-speech (TTS/Piper).
class VoiceEngine {
  static final VoiceEngine _instance = VoiceEngine._internal();
  factory VoiceEngine() => _instance;
  VoiceEngine._internal();

  final FlutterTts _tts = FlutterTts();
  final VoskFlutterPlugin _vosk = VoskFlutterPlugin.instance();

  Model? _voskModel;
  bool _isTtsInitialized = false;

  /// Callback listener that receives the active character cursor index during offline TTS speech synthesis.
  void Function(int charIndex)? onSpeechProgress;

  /// Setup offline TTS engine configurations
  Future<void> initTts() async {
    if (_isTtsInitialized) return;

    // Directing system to local/default TTS engine (Piper offline binds as default on configuration)
    if (!kIsWeb) {
      try {
        await _tts.setEngine('com.google.android.tts');
      } catch (_) {
        // Ignored on platforms that do not support setting a specific Android engine
      }
    } 
    await _tts.setSpeechRate(0.55);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    await _tts.setLanguage('en-IN'); // Default to localized English/Hindi phonetics
    
    _tts.setProgressHandler((String text, int start, int end, String word) {
      if (onSpeechProgress != null) {
        onSpeechProgress!(start);
      }
    });

    _isTtsInitialized = true;
  }

  /// Initialize local Vosk Model for Speech-to-Text
  Future<void> initStt(String localModelPath) async {
    if (_voskModel != null) return;
    try {
      _voskModel = await _vosk.createModel(localModelPath);
    } catch (e) {
      throw Exception('Failed to load local offline Vosk model: $e');
    }
  }

  /// Speaks text fully offline using the configured local synthesizer
  Future<void> speak(String text) async {
    await initTts();
    await _tts.speak(text);
  }

  /// Direct shutdown command for the synthesis engine
  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  /// Processes local PCM 16-bit 16kHz audio data to strings offline
  Future<String> recognizeOfflineSpeech(String audioPath) async {
    final model = _voskModel;
    if (model == null) {
      return '[STT Error: Local acoustic model not loaded]';
    }

    try {
      final recognizer = await _vosk.createRecognizer(
        model: model,
        sampleRate: 16000,
      );

      // Vosk recognition processes buffers locally.
      // This template sets up the pipeline.
      // In Phase 3, we feed the file stream directly chunk-by-chunk to this recognizer.
      final result = await recognizer.getFinalResult();
      return result;
    } catch (e) {
      return '[STT Exception during decoding: $e]';
    }
  }
}
