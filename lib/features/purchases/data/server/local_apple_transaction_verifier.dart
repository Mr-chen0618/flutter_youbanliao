import 'package:flutter/services.dart';

/// 只接受原生 StoreKit 的 verified 结果；Dart 交易状态不作为付款证明。
class VerifiedAppleTransaction {
  const VerifiedAppleTransaction({
    required this.transactionId,
    required this.productId,
    required this.accountToken,
    required this.environment,
    required this.purchaseDate,
  });
  final String transactionId;
  final String productId;
  final String accountToken;
  final String environment;
  final DateTime purchaseDate;
}

abstract class LocalAppleTransactionVerifier {
  Future<VerifiedAppleTransaction> verify(
    String transactionId,
    String productId, {
    String? transactionData,
  });
}

class StoreKitLocalTransactionVerifier
    implements LocalAppleTransactionVerifier {
  static const _channel = MethodChannel(
    'youbanliao/apple_purchase_verification',
  );

  static Future<void> finish(String transactionId, String productId) =>
      _channel.invokeMethod<void>('finishTransaction', {
        'transactionId': transactionId,
        'productId': productId,
      });

  static Future<Map<String, String>?> purchase(
    String productId,
    String accountToken,
  ) => _channel.invokeMapMethod<String, String>('purchaseProduct', {
    'productId': productId,
    'accountToken': accountToken,
  });

  @override
  Future<VerifiedAppleTransaction> verify(
    String transactionId,
    String productId, {
    String? transactionData,
  }) async {
    final result = await _channel
        .invokeMapMethod<String, dynamic>('verifyTransaction', {
          'transactionId': transactionId,
          'productId': productId,
          'verificationData': transactionData,
        });
    if (result == null ||
        result['transactionId'] != transactionId ||
        result['productId'] != productId ||
        result['accountToken'] is! String ||
        (result['accountToken'] as String).isEmpty ||
        !const {
          'Production',
          'Sandbox',
          'Xcode',
        }.contains(result['environment']) ||
        result['purchaseDateMs'] is! num) {
      throw StateError('苹果交易验证结果不完整');
    }
    return VerifiedAppleTransaction(
      transactionId: transactionId,
      productId: productId,
      accountToken: (result['accountToken'] as String).toLowerCase(),
      environment: result['environment'] as String,
      purchaseDate: DateTime.fromMillisecondsSinceEpoch(
        (result['purchaseDateMs'] as num).toInt(),
        isUtc: true,
      ),
    );
  }
}
