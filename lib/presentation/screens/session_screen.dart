import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/constants.dart';
import '../../core/utils/audio_manager.dart';
import '../../core/utils/voice_engine.dart';
import '../../core/utils/image_brake.dart';
import '../../core/utils/gemini_client.dart';
import '../widgets/sketch_pad.dart';
import '../widgets/vector_canvas.dart';
import '../widgets/lottie_feedback.dart';
import '../../domain/models/lesson.dart';

/// SessionScreen is the split-screen workspace where AI instruction,
/// local voice activity validation, drawing canvas, and token wallets merge.
class SessionScreen extends StatefulWidget {
  final Lesson? preloadedLesson;
  const SessionScreen({super.key, this.preloadedLesson});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final GlobalKey<SketchPadState> _sketchPadKey = GlobalKey<SketchPadState>();
  final AudioManager _audioManager = AudioManager();
  final VoiceEngine _voiceEngine = VoiceEngine();
  final GeminiClient _geminiClient = GeminiClient();

  List<String> _aiPaths = [
    // Starting default geometry preview (axis lines) with sync stamps
    '[char_index_sync_nodes:0] M 20 100 L 180 100',
    '[char_index_sync_nodes:15] M 100 20 L 100 180',
  ];

  String _narrationSubtitle = 'Tap the microphone to speak, draw on the blackboard, and tap Send to query your AI tutor.';
  LottieFeedbackType _feedbackState = LottieFeedbackType.thinking;
  bool _isLoading = false;
  String? _recordedAudioPath;
  
  // Real-time character index tracker for speech-to-drawing sync
  int _speechCharIndex = 0;

  @override
  void initState() {
    super.initState();
    
    // Register the TTS character index progress handler
    _voiceEngine.onSpeechProgress = (int charIndex) {
      if (mounted) {
        setState(() {
          _speechCharIndex = charIndex;
        });
      }
    };

    _voiceEngine.initTts().then((_) {
      if (widget.preloadedLesson != null && mounted) {
        setState(() {
          _narrationSubtitle = widget.preloadedLesson!.textContent;
          _aiPaths = widget.preloadedLesson!.vectorPaths;
          _feedbackState = LottieFeedbackType.success;
          _speechCharIndex = 0;
        });
        _voiceEngine.speak(_narrationSubtitle);
      }
    });
  }

  /// Start recording voice and override volume
  Future<void> _startVoiceCapture() async {
    try {
      // Explicit runtime permission request prior to mic capture
      final permissionStatus = await Permission.microphone.request();
      if (!permissionStatus.isGranted) {
        _showError('Microphone permission not granted.');
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final String path = '${tempDir.path}/vidya_input_${DateTime.now().millisecondsSinceEpoch}.pcm';
      
      setState(() {
        _recordedAudioPath = path;
        _feedbackState = LottieFeedbackType.listening;
      });
      
      await _audioManager.startRecording(path: path);
    } catch (e) {
      _showError('Microphone capture error: $e');
    }
  }

  /// Stop voice capture and restore speaker levels
  Future<void> _stopVoiceCapture() async {
    try {
      await _audioManager.stopRecording();
      setState(() {
        _feedbackState = LottieFeedbackType.thinking;
      });
    } catch (e) {
      _showError('Microphone release error: $e');
    }
  }

  /// Compile local drawings, parse user voice inputs, run brakes, and query Gemini
  Future<void> _processSessionStep() async {
    setState(() {
      _isLoading = true;
      _feedbackState = LottieFeedbackType.thinking;
      _narrationSubtitle = 'Analyzing sketches and voice data offline...';
    });

    try {
      // 1. Process local sketch input bytes
      final Uint8List? rawDrawing = await _sketchPadKey.currentState?.exportImageBytes();
      Uint8List? compressedDrawing;
      
      if (rawDrawing != null) {
        // Enforce grayscale & 800px max compression brake
        compressedDrawing = ImageBrake.compressToGrayscaleJpg(rawDrawing);
      }

      // 2. Local Voice Activity Detection (VAD) verification
      String userSpokenPrompt = 'Show me geometry help';
      if (_recordedAudioPath != null && File(_recordedAudioPath!).existsSync()) {
        final bool hasVoice = _audioManager.hasSpeechActivity(_recordedAudioPath!);
        
        if (!hasVoice) {
          // Reject coughs, throat clearings, and empty clicks
          setState(() {
            _feedbackState = LottieFeedbackType.error;
          });
          _showError('Vidya VAD: No speech detected (cough/throat clear filtered). Please speak clearly.');
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // Decode user speech query offline using Vosk
        final decodedSpeech = await _voiceEngine.recognizeOfflineSpeech(_recordedAudioPath!);
        if (decodedSpeech.isNotEmpty && !decodedSpeech.contains('STT Error')) {
          userSpokenPrompt = decodedSpeech;
        }
      }

      // 3. Dispatch payload (escalating reasoning since we pass custom coordinates/sketches)
      final responseText = await _geminiClient.generateContent(
        prompt: '$userSpokenPrompt. Please explain the mathematical concept and include any coordinate paths for drawings in standard SVG commands (e.g. M 10 10 L 90 90) wrapped inside <vector> tags. Prefix paths with character sync node offsets inside text, like [char_index_sync_nodes:30] command.',
        imageParts: compressedDrawing != null ? [compressedDrawing] : null,
        escalateReasoning: true,
      );

      // 4. Extract any vector instruction sets from the response text
      _extractVectorPaths(responseText);

      // 5. Update local subtitles and narrate response offline using Piper/System TTS
      setState(() {
        _narrationSubtitle = responseText.replaceAll(RegExp(r'<vector>[\s\S]*?</vector>'), '');
        _feedbackState = LottieFeedbackType.success;
        _speechCharIndex = 0; // Reset index for new speech
      });

      await _voiceEngine.speak(_narrationSubtitle);

    } catch (e) {
      setState(() {
        _feedbackState = LottieFeedbackType.error;
      });
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Extracts vector drawing patterns inside tags
  void _extractVectorPaths(String response) {
    final RegExp regExp = RegExp(r'<vector>([\s\S]*?)</vector>');
    final match = regExp.firstMatch(response);
    if (match != null) {
      final String rawPath = match.group(1)!.trim();
      final List<String> paths = rawPath
          .split('\n')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      
      if (paths.isNotEmpty) {
        setState(() {
          _aiPaths = paths;
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: VidyaColors.error),
    );
  }

  Color _getSubjectColor() {
    final cat = widget.preloadedLesson?.category.toLowerCase() ?? '';
    if (cat.contains('math')) return VidyaColors.chalkMath;
    if (cat.contains('science')) return VidyaColors.chalkScience;
    return VidyaColors.chalkEnglish;
  }

  double _getSubjectStrokeWidth() {
    final cat = widget.preloadedLesson?.category.toLowerCase() ?? '';
    if (cat.contains('math')) return VidyaLimits.mathStrokeWidth;
    if (cat.contains('science')) return VidyaLimits.scienceStrokeWidth;
    return VidyaLimits.englishStrokeWidth;
  }

  @override
  void dispose() {
    _voiceEngine.onSpeechProgress = null; // Unhook listener to prevent leaks
    _voiceEngine.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _getSubjectColor();
    final activeWidth = _getSubjectStrokeWidth();

    return Scaffold(
      backgroundColor: VidyaColors.globalBaseBackground,
      appBar: AppBar(
        title: Text(
          widget.preloadedLesson?.title ?? 'Interactive AI Lesson',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
        ),
        backgroundColor: VidyaColors.background,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Half: AI Vector Drawing & Subtitle
            Expanded(
              flex: 4,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                decoration: BoxDecoration(
                  color: VidyaColors.chalkboardBacking, // Chalkboard green background
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    // Chalk drawing view aligned to TTS
                    Expanded(
                      flex: 3,
                      child: Stack(
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: VectorCanvas(
                                pathsData: _aiPaths,
                                speechCharIndex: _speechCharIndex,
                                category: widget.preloadedLesson?.category ?? 'Mathematics',
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: LottieFeedback(
                              type: _feedbackState,
                              width: 45,
                              height: 45,
                            ),
                          ),
                          if (_isLoading)
                            const Center(
                              child: CircularProgressIndicator(color: VidyaColors.primary),
                            ),
                        ],
                      ),
                    ),
                    
                    // Subtitles card
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            _narrationSubtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: VidyaColors.textLight,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Half: Student SketchPad Blackboard & Controls
            Expanded(
              flex: 5,
              child: Container(
                margin: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0),
                decoration: BoxDecoration(
                  color: VidyaColors.chalkboardBacking, // Chalkboard green backing
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: activeColor.withOpacity(0.4), width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: activeColor.withOpacity(0.08),
                      blurRadius: 8,
                      spreadRadius: 2,
                    )
                  ],
                ),
                child: Stack(
                  children: [
                    SketchPad(
                      canvasKey: _sketchPadKey,
                      strokeColor: activeColor,
                      strokeWidth: activeWidth,
                    ),
                    
                    // Controls overlay
                    Positioned(
                      bottom: 12,
                      left: 12,
                      right: 12,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Clear Canvas
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: VidyaColors.textMuted, size: 28),
                            onPressed: () => _sketchPadKey.currentState?.clear(),
                            tooltip: 'Clear Blackboard',
                          ),

                          // Push to Talk Button (Hold or Tap simulation)
                          GestureDetector(
                            onTapDown: (_) => _startVoiceCapture(),
                            onTapUp: (_) => _stopVoiceCapture(),
                            onTapCancel: () => _stopVoiceCapture(),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _feedbackState == LottieFeedbackType.listening
                                    ? VidyaColors.error.withOpacity(0.2)
                                    : VidyaColors.primary.withOpacity(0.2),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _feedbackState == LottieFeedbackType.listening
                                      ? VidyaColors.error
                                      : VidyaColors.primary,
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                _feedbackState == LottieFeedbackType.listening ? Icons.mic : Icons.mic_none,
                                color: _feedbackState == LottieFeedbackType.listening
                                    ? VidyaColors.error
                                    : VidyaColors.primary,
                                size: 28,
                              ),
                            ),
                          ),

                          // Send to AI
                          IconButton(
                            icon: const Icon(Icons.send_rounded, color: VidyaColors.accent, size: 28),
                            onPressed: _isLoading ? null : _processSessionStep,
                            tooltip: 'Submit Session Query',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
