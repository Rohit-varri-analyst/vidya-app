import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:record/record.dart';

/// AudioManager handles high-performance local audio record streams,
/// enforces the Walkie-Talkie volume override bounds, and runs Voice Activity Detection (VAD).
class AudioManager {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  final AudioRecorder _recorder = AudioRecorder();
  double _originalVolume = 0.5;
  bool _isRecording = false;

  bool get isRecording => _isRecording;

  /// Starts capturing audio stream and immediately enforces the Walkie-Talkie Rule.
  Future<void> startRecording({required String path}) async {
    if (_isRecording) return;

    // 1. Assert hardware permissions
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      throw Exception('Microphone permission denied');
    }

    // 2. Fetch and cache user's current volume
    try {
      final currentVol = await FlutterVolumeController.getVolume();
      _originalVolume = currentVol ?? 0.5;
    } catch (_) {
      _originalVolume = 0.5;
    }

    // 3. WALKIE-TALKIE RULE: Immediately set speaker volume to 0.0 before mic stream fires.
    // Enforced at the absolute millisecond before recording starts to kill acoustic echo loops.
    try {
      await FlutterVolumeController.setVolume(0.0);
    } catch (_) {}

    // 4. Fire the local offline recording stream (sample rate aligned for Vosk: 16kHz mono PCM)
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );

    _isRecording = true;
  }

  /// Stops capturing audio and instantly restores system volume back to the original level.
  Future<String?> stopRecording() async {
    if (!_isRecording) return null;

    // 1. Close audio stream
    final path = await _recorder.stop();
    _isRecording = false;

    // 2. Restore system volume immediately to prevent audio dropping for output speech
    try {
      await FlutterVolumeController.setVolume(_originalVolume);
    } catch (_) {}

    return path;
  }

  /// Local Voice Activity Detection (VAD) algorithm to filter out throat clearing,
  /// coughing, and environmental silence from input streams.
  bool hasSpeechActivity(String path) {
    final file = File(path);
    if (!file.existsSync()) return false;

    try {
      final bytes = file.readAsBytesSync();
      // A minimum amount of PCM samples is required (e.g. 150ms of audio = 4800 bytes)
      if (bytes.length < 4800) {
        return false;
      }

      // Convert little-endian bytes to 16-bit integer PCM list
      final samples = Int16List.view(bytes.buffer);

      // Frame analysis size: 20ms frame = 320 samples at 16kHz
      const int frameSize = 320;
      final int totalFrames = samples.length ~/ frameSize;
      if (totalFrames == 0) return false;

      int speechFrameCount = 0;
      int noiseFrameCount = 0;
      int consecutiveSpeechFrames = 0;
      int maxConsecutiveSpeechFrames = 0;

      // Energy (RMS) boundaries for child speech on cheap mic lines
      const double silenceRmsThreshold = 600.0;
      const double speechRmsMin = 1500.0;
      const double speechRmsMax = 18000.0; // Above this is transient spikes (cough, clap, throat-clearing)

      for (int f = 0; f < totalFrames; f++) {
        double sumSquares = 0.0;
        int zeroCrossings = 0;

        for (int i = 0; i < frameSize - 1; i++) {
          final int idx = f * frameSize + i;
          if (idx >= samples.length) break;
          final double sampleVal = samples[idx].toDouble();
          sumSquares += sampleVal * sampleVal;

          // Compute zero-crossing occurrences
          if ((samples[idx] >= 0 && samples[idx + 1] < 0) || (samples[idx] < 0 && samples[idx + 1] >= 0)) {
            zeroCrossings++;
          }
        }

        final double rms = sqrt(sumSquares / frameSize);

        // Classify frame properties
        if (rms < silenceRmsThreshold) {
          consecutiveSpeechFrames = 0;
        } else if (rms >= speechRmsMin && rms <= speechRmsMax) {
          // Speech frames have medium frequency variation and stable energy
          if (zeroCrossings >= 10 && zeroCrossings <= 70) {
            speechFrameCount++;
            consecutiveSpeechFrames++;
            if (consecutiveSpeechFrames > maxConsecutiveSpeechFrames) {
              maxConsecutiveSpeechFrames = consecutiveSpeechFrames;
            }
          } else {
            noiseFrameCount++;
            consecutiveSpeechFrames = 0;
          }
        } else {
          // Too loud/abrupt: Transient coughs, mic contact clicks
          noiseFrameCount++;
          consecutiveSpeechFrames = 0;
        }
      }

      // VAD validation metrics:
      // - Speech must have a minimum sustained structure (e.g. >= 4 consecutive speech frames, ~80ms)
      // - Speech must cover at least 12% of the input recording length
      final double speechRatio = speechFrameCount / totalFrames;
      
      if (maxConsecutiveSpeechFrames >= 4 && speechRatio >= 0.12) {
        return true; // Valid voice activity
      }
      return false; // Transient throat clearing, noise or silence bypassed
    } catch (_) {
      // Fallback to true if processing error occurs to not lock out a child
      return true;
    }
  }

  /// Clean up native streams
  void dispose() {
    _recorder.dispose();
  }
}

