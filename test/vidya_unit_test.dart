import 'package:flutter_test/flutter_test.dart';
import '../lib/core/constants/constants.dart';
import '../lib/core/utils/vector_parser.dart';
import '../lib/domain/models/token_wallet.dart';

void main() {
  group('Vidya Core Architectural Units', () {
    test('TokenWallet default initialization and limit tracking validation', () {
      final wallet = TokenWallet.fresh();
      expect(wallet.inputTokensUsed, 0);
      expect(wallet.outputTokensUsed, 0);
      expect(wallet.isInputCapReached, false);
      expect(wallet.isOutputCapReached, false);

      final fullInputWallet = wallet.copyWith(
        inputTokensUsed: VidyaLimits.maxInputTokensPerMonth + 1,
      );
      expect(fullInputWallet.isInputCapReached, true);
      expect(fullInputWallet.isOutputCapReached, false);

      final fullOutputWallet = wallet.copyWith(
        outputTokensUsed: VidyaLimits.maxOutputTokensPerMonth + 1,
      );
      expect(fullOutputWallet.isInputCapReached, false);
      expect(fullOutputWallet.isOutputCapReached, true);
    });

    test('VectorParser SVG commands parsing coordinate structures', () {
      final path = VectorParser.parseSvgPath('M 0 0 L 100 100 Z');
      expect(path, isNotNull);
    });
  });
}
