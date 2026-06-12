import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/constants/constants.dart';
import 'domain/models/token_wallet.dart';
import 'data/repositories/token_wallet_repository.dart';
import 'presentation/widgets/vector_canvas.dart';
import 'core/utils/gemini_client.dart';
import 'presentation/widgets/lottie_feedback.dart';
import 'presentation/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const VidyaApp());
}

class VidyaApp extends StatelessWidget {
  const VidyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vidya Platform',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: VidyaColors.background,
        cardColor: VidyaColors.surface,
        colorScheme: const ColorScheme.dark().copyWith(
          primary: VidyaColors.primary,
          secondary: VidyaColors.accent,
          surface: VidyaColors.surface,
          error: VidyaColors.error,
        ),
      ),
      home: const VidyaBootstrapScreen(),
    );
  }
}

class VidyaBootstrapScreen extends StatefulWidget {
  const VidyaBootstrapScreen({super.key});

  @override
  State<VidyaBootstrapScreen> createState() => _VidyaBootstrapScreenState();
}

class _VidyaBootstrapScreenState extends State<VidyaBootstrapScreen> {
  final TokenWalletRepository _repository = TokenWalletRepository();
  final GeminiClient _geminiClient = GeminiClient();
  TokenWallet _wallet = TokenWallet.fresh();
  String _statusMessage = 'Offline Local Cache Active';

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    final wallet = await _repository.getLocalWallet();
    setState(() {
      _wallet = wallet;
    });
  }

  Future<void> _simulateTokenUse() async {
    setState(() {
      _statusMessage = 'Querying Gemini (Lite/Default mode)...';
    });
    try {
      final response = await _geminiClient.generateContent(
        prompt: 'Provide a one-sentence mathematical insight on geometry.',
        escalateReasoning: false,
      );
      final updated = await _repository.getLocalWallet();
      setState(() {
        _wallet = updated;
        _statusMessage = response;
      });
    } catch (e) {
      setState(() {
        _statusMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _resetTokens() async {
    final fresh = TokenWallet.fresh();
    await _repository.saveLocalWallet(fresh);
    setState(() {
      _wallet = fresh;
      _statusMessage = 'Token Wallet reset locally';
    });
  }

  Future<void> _syncCloud() async {
    setState(() {
      _statusMessage = 'Attempting background cloud sync...';
    });
    try {
      // Synced using a mock/test user ID. In production, this matches firebase_auth UID.
      final updated = await _repository.syncWithFirestore('sandbox_founder_id');
      setState(() {
        _wallet = updated;
        _statusMessage = 'Firestore Cloud Sync Completed successfully!';
      });
    } catch (e) {
      setState(() {
        // Fallback for simulation when network/Firebase isn't initialized yet
        _statusMessage = 'Cloud unreachable (Simulating offline state - cache secured)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final int totalInput = _wallet.inputTokensUsed + _wallet.pendingOfflineInput;
    final int totalOutput = _wallet.outputTokensUsed + _wallet.pendingOfflineOutput;
    final double inputPercent = (totalInput / VidyaLimits.maxInputTokensPerMonth).clamp(0.0, 1.0);
    final double outputPercent = (totalOutput / VidyaLimits.maxOutputTokensPerMonth).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Premium Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'V I D Y A',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          foreground: Paint()
                            ..shader = const LinearGradient(
                              colors: [VidyaColors.primary, VidyaColors.accent],
                            ).createShader(const Rect.fromLTWH(0.0, 0.0, 200.0, 70.0)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Educational Architecture Bootstrap',
                        style: TextStyle(
                          fontSize: 14,
                          color: VidyaColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: VidyaColors.accent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: VidyaColors.accent.withOpacity(0.3)),
                        ),
                        child: const Text(
                          'Phase 3 • Step 1',
                          style: TextStyle(
                            fontSize: 12,
                            color: VidyaColors.accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                          );
                        },
                        icon: const Icon(Icons.launch, size: 14, color: VidyaColors.accent),
                        label: const Text(
                          'Launch Client App',
                          style: TextStyle(fontSize: 11, color: VidyaColors.accent, fontWeight: FontWeight.bold),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Token Wallet Module Preview
              const Text(
                'Token Wallet Allocation Status',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: VidyaColors.textLight),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: VidyaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VidyaColors.textMuted.withOpacity(0.15)),
                ),
                child: Column(
                  children: [
                    // Status banner
                    Container(
                      padding: const EdgeInsets.all(10),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: VidyaColors.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _statusMessage,
                        style: const TextStyle(fontSize: 12, color: VidyaColors.accent, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Input tokens
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly Input Cap (1.5L)', style: TextStyle(color: VidyaColors.textMuted)),
                        Text('${totalInput.toString()} / ${VidyaLimits.maxInputTokensPerMonth}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: inputPercent,
                        minHeight: 10,
                        backgroundColor: VidyaColors.background,
                        valueColor: const AlwaysStoppedAnimation<Color>(VidyaColors.primary),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Output tokens
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly Output Cap (3.0L)', style: TextStyle(color: VidyaColors.textMuted)),
                        Text('${totalOutput.toString()} / ${VidyaLimits.maxOutputTokensPerMonth}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: outputPercent,
                        minHeight: 10,
                        backgroundColor: VidyaColors.background,
                        valueColor: const AlwaysStoppedAnimation<Color>(VidyaColors.accent),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Interaction Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _simulateTokenUse,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: VidyaColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Simulate AI Usage', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _syncCloud,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: VidyaColors.success.withOpacity(0.2),
                            side: const BorderSide(color: VidyaColors.success, width: 1),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          ),
                          child: const Icon(Icons.cloud_upload, color: VidyaColors.success),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _resetTokens,
                          icon: const Icon(Icons.refresh),
                          color: VidyaColors.textMuted,
                          tooltip: 'Reset Wallet',
                        )
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Vector Drawing Preview (Phase 2 Step 1 Proof of Concept)
              const Text(
                'Vector Canvas Engine Preview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: VidyaColors.textLight),
              ),
              const SizedBox(height: 12),
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: VidyaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VidyaColors.textMuted.withOpacity(0.15)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      const Center(
                        child: SizedBox(
                          width: 150,
                          height: 150,
                          child: VectorCanvas(
                            pathsData: [
                              // Coordinates for a Star drawing scaled to center (fits within 150x150 square)
                              'M 75 15 L 95 55 L 140 60 L 105 90 L 115 135 L 75 110 L 35 135 L 45 90 L 10 60 L 55 55 Z',
                              // Draw an inner core geometric circle/oval inside the star
                              'M 75 55 Q 90 55 90 75 Q 90 95 75 95 Q 60 95 60 75 Q 60 55 75 55 Z',
                            ],
                            strokeColor: VidyaColors.accent,
                            strokeWidth: 2.0,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Live SVG Path Math Render',
                            style: TextStyle(fontSize: 9, color: VidyaColors.textMuted, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Interactive Lottie micro-animations preview
              const Text(
                'Lottie Interactive Micro-animations',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: VidyaColors.textLight),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
                decoration: BoxDecoration(
                  color: VidyaColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VidyaColors.textMuted.withOpacity(0.15)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildLottiePreview(LottieFeedbackType.listening, 'Listening'),
                    _buildLottiePreview(LottieFeedbackType.thinking, 'Thinking'),
                    _buildLottiePreview(LottieFeedbackType.success, 'Correct'),
                    _buildLottiePreview(LottieFeedbackType.error, 'Error'),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // System Diagnostics Rule Overview
              const Text(
                'Engine Boundary Directives',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: VidyaColors.textLight),
              ),
              const SizedBox(height: 12),
              _buildDirectiveCard(
                icon: Icons.volume_off,
                title: 'Walkie-Talkie Safety Rule',
                subtitle: 'Forces speaker output to 0% at the microsecond mic opens.',
                color: VidyaColors.error,
              ),
              const SizedBox(height: 12),
              _buildDirectiveCard(
                icon: Icons.compress,
                title: 'Data Pack Brake',
                subtitle: 'Enforces grayscale downscale (< 800px, < 25KB) before upload.',
                color: VidyaColors.success,
              ),
              const SizedBox(height: 12),
              _buildDirectiveCard(
                icon: Icons.mic,
                title: 'Local Voice Processing',
                subtitle: 'Zero-billing offline Vosk & Piper engines configured in workspace.',
                color: VidyaColors.accent,
              ),
              const SizedBox(height: 32),

              // Rollout Track Overview
              const Text(
                'Project Build Phase Progress',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: VidyaColors.textLight),
              ),
              const SizedBox(height: 12),
              _buildProgressStep('Phase 1: Foundation & Brakes', 'Step 1: Init & Config (Active)', true),
              _buildProgressStep('Phase 2: Local AI & Graphics', 'Step 2: Vector CustomPainter & Gemini', false),
              _buildProgressStep('Phase 3: Screen Workflows', 'Step 3: Auth Dashboard & Canvas', false),
              _buildProgressStep('Phase 4: Optimization & Prod', 'Step 4: Obfuscation & Deployment', false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDirectiveCard({required IconData icon, required String title, required String subtitle, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VidyaColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VidyaColors.textMuted.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: VidyaColors.textMuted, fontSize: 12)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildProgressStep(String title, String details, bool isActive) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.radio_button_off,
            color: isActive ? VidyaColors.accent : VidyaColors.textMuted.withOpacity(0.5),
            size: 20,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  color: isActive ? VidyaColors.textLight : VidyaColors.textMuted,
                ),
              ),
              Text(
                details,
                style: TextStyle(
                  fontSize: 11,
                  color: isActive ? VidyaColors.accent : VidyaColors.textMuted.withOpacity(0.6),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLottiePreview(LottieFeedbackType type, String label) {
    return Column(
      children: [
        LottieFeedback(
          type: type,
          width: 50,
          height: 50,
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: VidyaColors.textMuted, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
