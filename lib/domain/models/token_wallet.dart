import '../../core/constants/constants.dart';

/// Data model representing the user's monthly token wallet and consumption limits.
class TokenWallet {
  final int inputTokensUsed;
  final int outputTokensUsed;
  final int pendingOfflineInput;
  final int pendingOfflineOutput;
  final DateTime lastReset;

  TokenWallet({
    required this.inputTokensUsed,
    required this.outputTokensUsed,
    required this.pendingOfflineInput,
    required this.pendingOfflineOutput,
    required this.lastReset,
  });

  /// True if the user has consumed the 1.5 Lakh monthly input token allotment
  bool get isInputCapReached => (inputTokensUsed + pendingOfflineInput) >= VidyaLimits.maxInputTokensPerMonth;

  /// True if the user has consumed the 3.0 Lakh monthly output token allotment
  bool get isOutputCapReached => (outputTokensUsed + pendingOfflineOutput) >= VidyaLimits.maxOutputTokensPerMonth;

  /// Creates a default wallet starting at 0 tokens
  factory TokenWallet.fresh() {
    return TokenWallet(
      inputTokensUsed: 0,
      outputTokensUsed: 0,
      pendingOfflineInput: 0,
      pendingOfflineOutput: 0,
      lastReset: DateTime.now(),
    );
  }

  /// Maps representation from raw local storage configurations
  factory TokenWallet.fromMap(Map<String, dynamic> map) {
    return TokenWallet(
      inputTokensUsed: map['inputTokensUsed'] as int? ?? 0,
      outputTokensUsed: map['outputTokensUsed'] as int? ?? 0,
      pendingOfflineInput: map['pendingOfflineInput'] as int? ?? 0,
      pendingOfflineOutput: map['pendingOfflineOutput'] as int? ?? 0,
      lastReset: map['lastReset'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['lastReset'] as int) 
          : DateTime.now(),
    );
  }

  /// Exports representation to database records
  Map<String, dynamic> toMap() {
    return {
      'inputTokensUsed': inputTokensUsed,
      'outputTokensUsed': outputTokensUsed,
      'pendingOfflineInput': pendingOfflineInput,
      'pendingOfflineOutput': pendingOfflineOutput,
      'lastReset': lastReset.millisecondsSinceEpoch,
    };
  }

  /// Modifies instances cleanly while preserving history
  TokenWallet copyWith({
    int? inputTokensUsed,
    int? outputTokensUsed,
    int? pendingOfflineInput,
    int? pendingOfflineOutput,
    DateTime? lastReset,
  }) {
    return TokenWallet(
      inputTokensUsed: inputTokensUsed ?? this.inputTokensUsed,
      outputTokensUsed: outputTokensUsed ?? this.outputTokensUsed,
      pendingOfflineInput: pendingOfflineInput ?? this.pendingOfflineInput,
      pendingOfflineOutput: pendingOfflineOutput ?? this.pendingOfflineOutput,
      lastReset: lastReset ?? this.lastReset,
    );
  }
}
