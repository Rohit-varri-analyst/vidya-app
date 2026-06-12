import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/token_wallet.dart';

/// Repository responsible for caching, debiting, and syncing user monthly token wallet allocations.
class TokenWalletRepository {
  static const String _prefKey = 'vidya_token_wallet';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Retrieves cached local wallet details or returns a fresh profile
  Future<TokenWallet> getLocalWallet() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_prefKey);
    if (data == null) {
      return TokenWallet.fresh();
    }
    try {
      final Map<String, dynamic> map = jsonDecode(data) as Map<String, dynamic>;
      return TokenWallet.fromMap(map);
    } catch (_) {
      return TokenWallet.fresh();
    }
  }

  /// Writes wallet details to the device SharedPreferences cache
  Future<void> saveLocalWallet(TokenWallet wallet) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, jsonEncode(wallet.toMap()));
  }

  /// Record local token usage offline, staging it for cloud sync
  Future<TokenWallet> consumeTokens(int input, int output) async {
    final wallet = await getLocalWallet();
    
    if (wallet.isInputCapReached || wallet.isOutputCapReached) {
      throw Exception('Vidya System Alert: Token wallet credit cap exceeded.');
    }

    final updated = wallet.copyWith(
      pendingOfflineInput: wallet.pendingOfflineInput + input,
      pendingOfflineOutput: wallet.pendingOfflineOutput + output,
    );

    await saveLocalWallet(updated);
    return updated;
  }

  /// Transactionally reconciles the local offline usage cache with Cloud Firestore
  Future<TokenWallet> syncWithFirestore(String userId) async {
    final localWallet = await getLocalWallet();
    final docRef = _firestore.collection('users').doc(userId);

    // If no offline consumption is queued, grab the server copy to refresh cache
    if (localWallet.pendingOfflineInput == 0 && localWallet.pendingOfflineOutput == 0) {
      final doc = await docRef.get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          final updated = localWallet.copyWith(
            inputTokensUsed: data['inputTokensUsed'] as int? ?? 0,
            outputTokensUsed: data['outputTokensUsed'] as int? ?? 0,
            lastReset: (data['lastReset'] as Timestamp?)?.toDate() ?? localWallet.lastReset,
          );
          await saveLocalWallet(updated);
          return updated;
        }
      }
      return localWallet;
    }

    final int toSyncInput = localWallet.pendingOfflineInput;
    final int toSyncOutput = localWallet.pendingOfflineOutput;

    // Use a Firestore Transaction to merge online & offline usages
    await _firestore.runTransaction((transaction) async {
      final doc = await transaction.get(docRef);
      if (!doc.exists) {
        transaction.set(docRef, {
          'inputTokensUsed': toSyncInput,
          'outputTokensUsed': toSyncOutput,
          'lastReset': Timestamp.fromDate(localWallet.lastReset),
        });
      } else {
        final data = doc.data()!;
        final remoteReset = (data['lastReset'] as Timestamp?)?.toDate() ?? localWallet.lastReset;
        
        // If the server's month has reset, initialize with the new local values
        if (remoteReset.isAfter(localWallet.lastReset)) {
          transaction.update(docRef, {
            'inputTokensUsed': toSyncInput,
            'outputTokensUsed': toSyncOutput,
            'lastReset': Timestamp.fromDate(remoteReset),
          });
        } else {
          // Increment existing usage safely
          transaction.update(docRef, {
            'inputTokensUsed': FieldValue.increment(toSyncInput),
            'outputTokensUsed': FieldValue.increment(toSyncOutput),
          });
        }
      }
    });

    // Clean local queue upon cloud validation success
    final postSyncWallet = await getLocalWallet();
    final freshDoc = await docRef.get();
    final freshData = freshDoc.data()!;

    final finalWallet = postSyncWallet.copyWith(
      inputTokensUsed: freshData['inputTokensUsed'] as int? ?? 0,
      outputTokensUsed: freshData['outputTokensUsed'] as int? ?? 0,
      pendingOfflineInput: (postSyncWallet.pendingOfflineInput - toSyncInput).clamp(0, 999999),
      pendingOfflineOutput: (postSyncWallet.pendingOfflineOutput - toSyncOutput).clamp(0, 999999),
      lastReset: (freshData['lastReset'] as Timestamp?)?.toDate() ?? postSyncWallet.lastReset,
    );

    await saveLocalWallet(finalWallet);
    return finalWallet;
  }
}
