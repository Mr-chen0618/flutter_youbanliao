import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../data/model/apple_product.dart';
import '../../data/repository/purchase_fulfillment_repository.dart';
import '../../data/server/apple_purchase_gateway.dart';

class ApplePurchaseState {
  const ApplePurchaseState({
    this.products = const {},
    this.entitlements = const {},
    this.loading = false,
    this.busy = false,
    this.available = false,
    this.message,
    this.messageProduct,
    this.unfinishedCount = 0,
    this.recoveryFailed = false,
  });
  final Map<String, ProductDetails> products;
  final Map<String, PurchaseEntitlements> entitlements;
  final bool loading;
  final bool busy;
  final bool available;
  final String? message;
  final AppleProduct? messageProduct;
  final int unfinishedCount;
  final bool recoveryFailed;
}

/// 应用级交易监听器，离开页面不取消；所有交易按队列验证和 finish。
class ApplePurchaseController {
  ApplePurchaseController({
    required this.gateway,
    required this.fulfillment,
    required this.currentAccountId,
    required this.supported,
    Future<void> Function(Duration)? retryDelay,
  }) : _retryDelay = retryDelay ?? Future<void>.delayed;
  final Future<void> Function(Duration) _retryDelay;
  final ApplePurchaseGateway gateway;
  final PurchaseFulfillmentRepository fulfillment;
  final String? Function() currentAccountId;
  final bool supported;
  final _changes = StreamController<ApplePurchaseState>.broadcast(sync: true);
  final _products = <String, ProductDetails>{};
  final _entitlements = <String, PurchaseEntitlements>{};
  final _unfinished = <String, PurchaseDetails>{};
  final _delivered = <String>{};
  final _finished = <String>{};
  final _needsAppleSync = <String>{};
  final _deliveryOwners = <String, String>{};
  final _entitlementRevision = <String, int>{};
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Future<void> _queue = Future.value();
  bool _disposed = false;
  bool _loading = false;
  bool _busy = false;
  bool _confirming = false;
  bool _available = false;
  bool _started = false;
  bool _recoveryFailed = false;
  String? _message;
  AppleProduct? _messageProduct;

  ApplePurchaseState get state => ApplePurchaseState(
    products: Map.unmodifiable(_products),
    entitlements: Map.unmodifiable(_entitlements),
    loading: _loading,
    busy: _busy || _confirming,
    available: _available,
    message: _message,
    messageProduct: _messageProduct,
    unfinishedCount: _unfinished.length,
    recoveryFailed: _recoveryFailed,
  );
  Stream<ApplePurchaseState> watch() => Stream.multi((sink) {
    final subscription = _changes.stream.listen(sink.addSync);
    sink.addSync(state);
    sink.onCancel = subscription.cancel;
  });
  void _emit([String? message, AppleProduct? messageProduct]) {
    if (_disposed) return;
    _message = message;
    _messageProduct = messageProduct;
    _changes.add(state);
  }

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    if (!supported) {
      _emit('苹果支付仅支持 iOS');
      return;
    }
    try {
      // 先订阅，再查询商品，接收上次启动尚未完成的交易。
      _subscription = gateway.updates.listen(
        _enqueue,
        onError: (Object _) {
          _busy = false;
          _emit('购买状态获取失败，请稍后重试');
        },
      );
      await _recoverUnfinished();
      await reloadProducts();
    } catch (_) {
      _emit('苹果商店连接失败，请稍后重试');
    }
  }

  Future<void> reloadProducts({
    AppleProduct? Function()? selectedProduct,
  }) async {
    await _reloadProducts(selectedProduct: selectedProduct);
  }

  Future<bool> _reloadProducts({
    AppleProduct? Function()? selectedProduct,
  }) async {
    if (!supported || _loading || _disposed) return false;
    _loading = true;
    _emit(selectedProduct == null ? null : '正在重新查询所选套餐…');
    try {
      _available = await gateway.isAvailable().timeout(
        const Duration(seconds: 12),
      );
      if (!_available) {
        _emit('当前无法使用苹果支付');
        return false;
      }
      for (var attempt = 1; ; attempt++) {
        if (_disposed) return false;
        try {
          final response = await gateway
              .query(AppleProduct.values.map((p) => p.productId).toSet())
              .timeout(const Duration(seconds: 12));
          if (_disposed) return false;
          final requestedProduct = selectedProduct?.call();
          final products = <String, ProductDetails>{
            for (final product in response.productDetails)
              if (AppleProduct.find(product.id) != null &&
                  gateway.isConsumable(product))
                product.id: product,
          };
          if (products.isEmpty &&
              (response.error != null ||
                  (requestedProduct == null &&
                      response.productDetails.isEmpty))) {
            throw StateError('苹果商品尚未返回');
          }
          // 仅在查询返回有效结果后替换；短暂网络失败不丢弃本次启动中已获取的商品。
          _products
            ..clear()
            ..addAll(products);
          if (requestedProduct != null &&
              !products.containsKey(requestedProduct.productId)) {
            if (response.productDetails.any(
              (product) => product.id == requestedProduct.productId,
            )) {
              _emit('所选套餐的 App Store 商品类型不匹配，暂不可购买', requestedProduct);
            } else {
              if (attempt < 3) {
                _emit('正在重新查询所选套餐…');
                await _retryDelay(Duration(milliseconds: 500 * attempt));
                continue;
              }
              _emit(
                response.error != null
                    ? 'App Store 查询所选套餐失败，请稍后重试'
                    : 'App Store 未返回所选套餐，暂不可购买。请切换套餐或稍后重试',
                requestedProduct,
              );
            }
            return false;
          }
          _emit(
            products.length < AppleProduct.values.length
                ? '部分商品暂不可购买，请稍后刷新'
                : null,
          );
          return true;
        } catch (_) {
          if (attempt == 3) rethrow;
          _emit('正在连接苹果商店…');
          await _retryDelay(Duration(milliseconds: 500 * attempt));
        }
      }
    } catch (_) {
      _available = _products.isNotEmpty;
      _emit(
        selectedProduct != null
            ? '无法从 App Store 查询所选套餐，请检查网络后重试'
            : _products.isEmpty
            ? '暂时无法连接苹果商店，请稍后重试'
            : '商品刷新未完成，可稍后重试',
        selectedProduct?.call(),
      );
      return false;
    } finally {
      _loading = false;
      _emit(_message, _messageProduct);
    }
  }

  bool get canRequestPurchase =>
      !_disposed &&
      supported &&
      fulfillment.isConfigured &&
      currentAccountId() != null &&
      !_loading &&
      !_busy &&
      !_confirming &&
      !_recoveryFailed &&
      _unfinished.isEmpty;

  bool canBuy(AppleProduct product) =>
      canRequestPurchase &&
      _available &&
      _products.containsKey(product.productId);

  /// 重查后仅继续本次点击对应的套餐和业务账号。
  Future<void> requestPurchase(
    AppleProduct product, {
    required bool Function() isSelectionCurrent,
  }) async {
    if (!canRequestPurchase) return;
    if (canBuy(product)) {
      await buy(product);
      return;
    }

    final accountId = currentAccountId();
    if (!await _reloadProducts(selectedProduct: () => product) ||
        _disposed ||
        !isSelectionCurrent()) {
      return;
    }
    if (currentAccountId() != accountId) {
      _emit('登录账号已变化，请重新点击购买');
      return;
    }
    if (_recoveryFailed || _unfinished.isNotEmpty) {
      _emit('请先重试确认未完成的购买');
      return;
    }
    await buy(product);
  }

  Future<void> buy(AppleProduct product) async {
    if (!canBuy(product)) return;
    final accountId = currentAccountId()!;
    final productDetails = _products[product.productId]!;
    _busy = true;
    _emit('正在连接苹果支付');
    try {
      final token = await fulfillment
          .accountToken(accountId)
          .timeout(const Duration(seconds: 20));
      if (_disposed) return;
      if (currentAccountId() != accountId) throw StateError('登录账号已变化');
      if (!RegExp(
        r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
      ).hasMatch(token)) {
        throw StateError('无效账号标识');
      }
      final result = await gateway.buy(productDetails, token);
      if (result != null && !_disposed) {
        _enqueue([result]);
        await _queue;
      }
    } catch (_) {
      _busy = false;
      _emit('购买未能发起，请检查账号与网络后重试');
    }
  }

  void _enqueue(List<PurchaseDetails> purchases) {
    _queue = _queue.then((_) async {
      for (final purchase in purchases) {
        if (_disposed) return;
        await _handle(purchase);
      }
    });
  }

  Future<void> _handle(PurchaseDetails purchase) async {
    if (AppleProduct.find(purchase.productID) == null) return;
    if (purchase.status == PurchaseStatus.pending) {
      _busy = true;
      _emit('等待苹果确认付款');
      return;
    }
    if (purchase.status == PurchaseStatus.error ||
        purchase.status == PurchaseStatus.canceled) {
      _busy = false;
      try {
        if (purchase.pendingCompletePurchase) await gateway.complete(purchase);
        _emit(
          purchase.status == PurchaseStatus.canceled ? '已取消购买' : '购买失败，请稍后重试',
        );
      } catch (_) {
        _emit('交易结束处理失败，请稍后重试');
      }
      return;
    }
    final id = purchase.purchaseID;
    if (id == null || id.isEmpty) {
      _busy = false;
      _recoveryFailed = true;
      _emit('Apple 交易信息不完整，请重试确认');
      return;
    }
    // 不同签名交易（含不同环境/更新后的撤销信息）不能共享内存发放缓存。
    final key =
        '${purchase.productID}:$id:${purchase.verificationData.serverVerificationData}';
    if (_finished.contains(key)) return;
    _unfinished[key] = purchase;
    _busy = true;
    _emit('正在确认购买结果');
    try {
      if (!_delivered.contains(key)) {
        final result = await fulfillment
            .verifyAndDeliver(purchase)
            .timeout(const Duration(seconds: 30));
        if (result.accountId.isEmpty || result.coinBalance < 0) {
          throw StateError('无效权益');
        }
        _entitlements[result.accountId] = result;
        _entitlementRevision[result.accountId] =
            (_entitlementRevision[result.accountId] ?? 0) + 1;
        _delivered.add(key);
        _deliveryOwners[key] = result.accountId;
      }
      // 只有已验证并持久化发放，才结束 Apple 交易。
      if (purchase.pendingCompletePurchase) {
        await gateway.complete(purchase).timeout(const Duration(seconds: 20));
        _finished.add(key);
      }
      _unfinished.removeWhere((pendingKey, pending) {
        if (!_sameOrder(purchase, pending)) return false;
        _needsAppleSync.remove(pendingKey);
        return true;
      });
      _emit(
        _deliveryOwners[key] == currentAccountId() ? '购买成功，权益已到账' : '购买已保存至原账号',
      );
    } catch (error) {
      if (error is PlatformException && error.code == 'transaction_not_found') {
        _needsAppleSync.add(key);
      } else {
        _needsAppleSync.remove(key);
      }
      _emit(switch (error) {
        PlatformException(code: 'transaction_not_found') =>
          'Apple 交易还未同步，请重试确认',
        PlatformException(code: 'transaction_unverified') =>
          'Apple 交易验证未通过，请重试确认或联系客服',
        _ when _delivered.contains(key) => '权益已到账，Apple 订单尚未确认完成，请重试确认',
        _ => '购买权益还未保存，请重试确认或联系客服',
      });
    } finally {
      _busy = false;
      _emit(_message, _messageProduct);
    }
  }

  Future<void> retryUnfinished({bool userInitiated = false}) async {
    if (_busy || _confirming || _disposed) return;
    _confirming = true;
    _emit('正在重新确认购买结果');
    try {
      await _recoverUnfinished(includeLocal: true);
      if (userInitiated &&
          !_disposed &&
          (_recoveryFailed || _needsAppleSync.isNotEmpty)) {
        _emit('正在与 App Store 同步购买记录');
        try {
          await gateway.syncTransactions();
        } catch (_) {
          _emit('Apple 购买记录同步未完成，请稍后重试确认');
          return;
        }
        await _recoverUnfinished(includeLocal: true);
      }
      if (_message == '正在重新确认购买结果' || _message == '正在与 App Store 同步购买记录') {
        _emit('Apple 暂无待确认交易');
      }
    } finally {
      _confirming = false;
      _emit(_message, _messageProduct);
    }
  }

  bool _sameOrder(PurchaseDetails first, PurchaseDetails second) {
    if (first.productID != second.productID ||
        first.purchaseID != second.purchaseID) {
      return false;
    }
    final firstData = first.verificationData.serverVerificationData;
    final secondData = second.verificationData.serverVerificationData;
    if (firstData.isEmpty || secondData.isEmpty || firstData == secondData) {
      return true;
    }
    final environment = _transactionEnvironment(firstData);
    return environment != null &&
        environment == _transactionEnvironment(secondData);
  }

  // 仅在刷新队列时归并同一环境的回调。发放始终使用原生验证结果。
  String? _transactionEnvironment(String signed) {
    final parts = signed.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final fields = jsonDecode(payload);
      final environment = fields is Map ? fields['environment'] : null;
      return switch (environment) {
        'Production' || 'Sandbox' || 'Xcode' => environment as String,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  Future<void> _recoverUnfinished({bool includeLocal = false}) async {
    try {
      final purchases = await gateway.unfinished().timeout(
        const Duration(seconds: 20),
      );
      if (_disposed) return;
      _recoveryFailed = false;
      _enqueue([
        ...purchases,
        if (includeLocal)
          ..._unfinished.values.where(
            (pending) => !purchases.any((fresh) => _sameOrder(fresh, pending)),
          ),
      ]);
      await _queue;
    } catch (_) {
      _recoveryFailed = true;
      _emit('未完成交易查询失败，请稍后重试');
    }
  }

  Future<void> refreshEntitlements(String accountId) async {
    if (!fulfillment.isConfigured) return;
    final revision = _entitlementRevision[accountId] ?? 0;
    try {
      final result = await fulfillment
          .loadEntitlements(accountId)
          .timeout(const Duration(seconds: 20));
      if (result.accountId != accountId) throw StateError('账号不匹配');
      if (result.coinBalance < 0) throw StateError('无效余额');
      if ((_entitlementRevision[accountId] ?? 0) != revision) return;
      _entitlements[accountId] = result;
      _emit();
    } catch (_) {
      _emit('权益更新失败，请稍后重试');
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
    await _queue;
    await _changes.close();
  }
}
