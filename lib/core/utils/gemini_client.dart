import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../data/repositories/token_wallet_repository.dart';

/// GeminiClient manages remote calls to the Gemini LLM and updates the token wallets.
class GeminiClient {
  static final GeminiClient _instance = GeminiClient._internal();
  factory GeminiClient() => _instance;
  GeminiClient._internal();

  final TokenWalletRepository _walletRepository = TokenWalletRepository();

  // Load API key from compile-time environments or fall back to safe placeholder
  final String _apiKey = const String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'PLACEHOLDER_API_KEY',
  );

  /// Triggers a contents generation call on Gemini.
  /// Automatically redirects to gemini-2.5-flash for escalated complex tasks,
  /// otherwise defaults to low-cost gemini-2.5-flash-lite.
  Future<String> generateContent({
    required String prompt,
    List<Uint8List>? imageParts,
    bool escalateReasoning = false,
  }) async {
    // 1. Perform local quota check before dispatching queries
    final wallet = await _walletRepository.getLocalWallet();
    if (wallet.isInputCapReached || wallet.isOutputCapReached) {
      throw Exception('Vidya Token Quota Met: Please sync your account or reset wallet credits.');
    }

    // 2. Select appropriate reasoning engine based on complexity demands
    final String modelIdentifier = escalateReasoning 
        ? 'gemini-2.5-flash' 
        : 'gemini-2.5-flash-lite';

    if (_apiKey == 'PLACEHOLDER_API_KEY') {
      // Offline fallback: Simulate response and record standard token usage metrics
      const int simulatedInputTokens = 1200;
      const int simulatedOutputTokens = 2400;
      await _walletRepository.consumeTokens(simulatedInputTokens, simulatedOutputTokens);
      return '[Simulated Offline Content Response (No API Key set in environment)]\nGenerated using: $modelIdentifier';
    }

    try {
      final model = GenerativeModel(
        model: modelIdentifier,
        apiKey: _apiKey,
      );

      final List<Content> contentsList = [];

      if (imageParts != null && imageParts.isNotEmpty) {
        final List<DataPart> dataParts = imageParts
            .map((bytes) => DataPart('image/jpeg', bytes))
            .toList();
        contentsList.add(Content.multi([TextPart(prompt), ...dataParts]));
      } else {
        contentsList.add(Content.text(prompt));
      }

      // 3. Dispatch the generative content call
      final response = await model.generateContent(contentsList);

      // 4. Capture exact token usage counts directly from API metadata
      final int promptCount = response.usageMetadata?.promptTokenCount ?? 0;
      final int candidateCount = response.usageMetadata?.candidatesTokenCount ?? 0;

      // 5. Commit usage to local storage wallet
      await _walletRepository.consumeTokens(promptCount, candidateCount);

      return response.text ?? '';
    } catch (e) {
      throw Exception('Gemini Engine Error: $e');
    }
  }
}
