import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_app_framework/features/auth/data/model/auth_session.dart';
import 'package:flutter_app_framework/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_app_framework/features/purchases/presentation/providers/apple_purchase_provider.dart';
import 'package:flutter_app_framework/features/user/presentation/pages/profile_shop_page.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter_app_framework/features/purchases/data/model/apple_product.dart';
import 'package:flutter_app_framework/features/purchases/data/repository/purchase_fulfillment_repository.dart';
import 'package:flutter_app_framework/features/purchases/data/server/apple_purchase_gateway.dart';
import 'package:flutter_app_framework/features/purchases/presentation/providers/apple_purchase_controller.dart';

const serverToken = '9b73ea44-cf23-43ba-902b-c1c8434dd0f3';
ProductDetails detail(AppleProduct p) => ProductDetails(
  id: p.productId,
  title: p.name,
  description: p.name,
  price: p == AppleProduct.coins820 ? 'HK\$88.00' : '¥${p.previewPrice}',
  rawPrice: p.previewPrice.toDouble(),
  currencyCode: 'CNY',
);
PurchaseDetails purchase({
  String? id = 'tx1',
  PurchaseStatus status = PurchaseStatus.purchased,
  AppleProduct product = AppleProduct.coins60,
  String receipt = 'signed-jws',
}) => PurchaseDetails(
  purchaseID: id,
  productID: product.productId,
  verificationData: PurchaseVerificationData(
    localVerificationData: '',
    serverVerificationData: receipt,
    source: 'app_store',
  ),
  transactionDate: '1',
  status: status,
)..pendingCompletePurchase = status != PurchaseStatus.pending;

class FakeGateway implements ApplePurchaseGateway {
  final stream = StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  final completions = <String?>[];
  Set<String> queried = {};
  int queryFailures = 0;
  int queryCalls = 0;
  String? boughtId;
  String? boughtToken;
  bool available = true;
  int syncCalls = 0;
  void Function()? onSync;
  bool failComplete = false;
  bool buyResult = true;
  PurchaseDetails? purchaseResult;
  bool wrongType = false;
  Completer<void>? queryWait;
  List<ProductDetails>? results;
  final queuedResults = <List<ProductDetails>>[];
  List<PurchaseDetails> previous = [];
  @override
  Stream<List<PurchaseDetails>> get updates => stream.stream;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<ProductDetailsResponse> query(Set<String> ids) async {
    queried = ids;
    queryCalls++;
    await queryWait?.future;
    if (queryFailures-- > 0) throw StateError('transient store error');
    return ProductDetailsResponse(
      productDetails: queuedResults.isNotEmpty
          ? queuedResults.removeAt(0)
          : results ?? AppleProduct.values.map(detail).toList(),
      notFoundIDs: [],
    );
  }

  @override
  Future<List<PurchaseDetails>> unfinished() async => List.of(previous);
  @override
  Future<void> syncTransactions() async {
    syncCalls++;
    onSync?.call();
  }

  @override
  bool isConsumable(ProductDetails product) => !wrongType;
  @override
  Future<PurchaseDetails?> buy(ProductDetails product, String token) async {
    boughtId = product.id;
    boughtToken = token;
    if (!buyResult) throw StateError('purchase failed to start');
    return purchaseResult;
  }

  @override
  Future<void> complete(PurchaseDetails p) async {
    if (failComplete) throw StateError('offline');
    completions.add(p.purchaseID);
    previous.removeWhere((old) => old.purchaseID == p.purchaseID);
  }

  Future<void> send(PurchaseDetails p) async {
    stream.add([p]);
    await Future<void>.delayed(Duration.zero);
  }
}

class FakeFulfillment implements PurchaseFulfillmentRepository {
  bool configured = true;
  bool fail = false;
  bool transactionNotFound = false;
  int deliveries = 0;
  Completer<String>? tokenWait;
  Completer<PurchaseEntitlements>? loadWait;
  String? environment;
  @override
  bool get isConfigured => configured;
  @override
  Future<String> accountToken(String id) async =>
      tokenWait == null ? serverToken : await tokenWait!.future;
  @override
  Future<PurchaseEntitlements> loadEntitlements(String id) async =>
      loadWait == null
      ? PurchaseEntitlements(
          accountId: id,
          coinBalance: 0,
          environment: environment,
        )
      : await loadWait!.future;
  @override
  Future<PurchaseEntitlements> verifyAndDeliver(
    PurchaseDetails purchase,
  ) async {
    if (transactionNotFound) {
      throw PlatformException(code: 'transaction_not_found');
    }
    if (fail) throw StateError('verification failed');
    deliveries++;
    return const PurchaseEntitlements(accountId: 'A', coinBalance: 60);
  }
}

void main() {
  late FakeGateway gateway;
  late FakeFulfillment backend;
  late ApplePurchaseController controller;
  String? active;
  setUp(() {
    gateway = FakeGateway();
    backend = FakeFulfillment();
    active = 'A';
    controller = ApplePurchaseController(
      gateway: gateway,
      fulfillment: backend,
      currentAccountId: () => active,
      supported: true,
      retryDelay: (_) async {},
    );
  });
  tearDown(() async {
    await controller.dispose();
    await gateway.stream.close();
  });
  test(
    'catalog queries all six exact product IDs and preserves StoreKit price',
    () async {
      await controller.start();
      expect(gateway.queried, {
        'youbanliao.coins.60',
        'youbanliao.coins.320',
        'youbanliao.coins.820',
        'youbanliao.vip.1month',
        'youbanliao.vip.3months',
        'youbanliao.vip.12months',
      });
      expect(
        controller.state.products[AppleProduct.coins820.productId]!.price,
        'HK\$88.00',
      );
      expect(AppleProduct.coins820.previewPrice, 80);
    },
  );
  test(
    'missing products and wrong StoreKit product type cannot be bought',
    () async {
      gateway.results = [detail(AppleProduct.coins60)];
      await controller.start();
      expect(controller.canBuy(AppleProduct.coins820), isFalse);
      gateway.wrongType = true;
      await controller.reloadProducts();
      expect(controller.canBuy(AppleProduct.coins60), isFalse);
    },
  );
  test('no backend or no signed-in account cannot open payment', () async {
    backend.configured = false;
    await controller.start();
    await controller.buy(AppleProduct.coins60);
    expect(gateway.boughtId, isNull);
    backend.configured = true;
    active = null;
    expect(controller.canBuy(AppleProduct.coins60), isFalse);
  });
  test('unavailable store never sends purchase', () async {
    gateway.available = false;
    await controller.start();
    await controller.buy(AppleProduct.coins60);
    expect(gateway.boughtId, isNull);
  });
  test(
    'membership uses consumable flow with server UUID and waits for callback',
    () async {
      await controller.start();
      await controller.buy(AppleProduct.vip12);
      expect(gateway.boughtId, 'youbanliao.vip.12months');
      expect(gateway.boughtToken, serverToken);
      expect(controller.state.busy, isTrue);
      expect(backend.deliveries, 0);
      await controller.buy(AppleProduct.coins60);
      expect(gateway.boughtId, 'youbanliao.vip.12months');
      await gateway.send(purchase(status: PurchaseStatus.canceled));
      expect(controller.state.busy, isFalse);
      expect(backend.deliveries, 0);
    },
  );
  test('failed purchase start releases button lock', () async {
    gateway.buyResult = false;
    await controller.start();
    await controller.buy(AppleProduct.coins60);
    expect(controller.state.busy, isFalse);
  });
  test('switching accounts during account token fetch stops payment', () async {
    backend.tokenWait = Completer();
    await controller.start();
    final buying = controller.buy(AppleProduct.coins60);
    active = 'B';
    backend.tokenWait!.complete(serverToken);
    await buying;
    expect(gateway.boughtId, isNull);
  });
  test('pending and errors do not deliver credits', () async {
    await controller.start();
    await gateway.send(purchase(status: PurchaseStatus.pending));
    expect(controller.state.busy, isTrue);
    expect(gateway.completions, isEmpty);
    await gateway.send(purchase(status: PurchaseStatus.error));
    expect(controller.state.busy, isFalse);
    expect(backend.deliveries, 0);
  });
  test(
    'verification failure keeps transaction unfinished and retry delivers once',
    () async {
      backend.fail = true;
      await controller.start();
      await gateway.send(purchase());
      expect(gateway.completions, isEmpty);
      expect(controller.state.unfinishedCount, 1);
      expect(controller.canBuy(AppleProduct.coins60), isFalse);
      backend.fail = false;
      await controller.retryUnfinished();
      expect(backend.deliveries, 1);
      expect(gateway.completions, ['tx1']);
      expect(controller.state.unfinishedCount, 0);
    },
  );
  test(
    'duplicate callbacks and finish retry never redeliver in same launch',
    () async {
      gateway.failComplete = true;
      await controller.start();
      await gateway.send(purchase());
      expect(backend.deliveries, 1);
      expect(controller.state.unfinishedCount, 1);
      gateway.failComplete = false;
      await controller.retryUnfinished();
      await gateway.send(purchase());
      expect(backend.deliveries, 1);
      expect(gateway.completions, ['tx1']);
      expect(controller.state.unfinishedCount, 0);
    },
  );
  test('two coin purchases finish and leave the third available', () async {
    await controller.start();
    for (final id in ['first', 'second']) {
      gateway.purchaseResult = purchase(id: id);
      await controller.buy(AppleProduct.coins60);
      await gateway.send(purchase(id: id));
      expect(controller.canBuy(AppleProduct.coins60), isTrue);
    }
    expect(backend.deliveries, 2);
    expect(gateway.completions, ['first', 'second']);
  });
  test(
    'manual confirmation syncs a missing Apple transaction and credits once',
    () async {
      await controller.start();
      backend.transactionNotFound = true;
      await gateway.send(purchase());
      expect(controller.canBuy(AppleProduct.coins60), isFalse);

      await controller.retryUnfinished();
      expect(gateway.syncCalls, 0);
      expect(backend.deliveries, 0);

      gateway.onSync = () {
        backend.transactionNotFound = false;
        gateway.previous = [purchase()];
      };
      await controller.retryUnfinished(userInitiated: true);
      expect(gateway.syncCalls, 1);
      expect(controller.canBuy(AppleProduct.coins60), isTrue);
      expect(backend.deliveries, 1);
      expect(gateway.completions, ['tx1']);
    },
  );
  test(
    'retry replaces stale signed data for the same Sandbox transaction',
    () async {
      String receipt(String version) {
        final payload = base64Url.encode(
          utf8.encode(
            jsonEncode({'environment': 'Sandbox', 'version': version}),
          ),
        );
        return 'test.$payload.signature';
      }

      await controller.start();
      backend.transactionNotFound = true;
      await gateway.send(purchase(receipt: receipt('stale')));
      backend.transactionNotFound = false;
      gateway.previous = [purchase(receipt: receipt('fresh'))];

      await controller.retryUnfinished(userInitiated: true);

      expect(gateway.syncCalls, 0);
      expect(gateway.completions, ['tx1']);
      expect(backend.deliveries, 1);
      expect(controller.canBuy(AppleProduct.coins60), isTrue);
    },
  );
  test(
    'startup queries unfinished StoreKit transactions without a shop page',
    () async {
      gateway.previous = [purchase()];
      await controller.start();
      expect(backend.deliveries, 1);
      expect(gateway.completions, ['tx1']);
    },
  );
  test(
    'late transaction after account switch updates only original account',
    () async {
      await controller.start();
      active = 'B';
      await gateway.send(purchase());
      expect(controller.state.entitlements['A']!.coinBalance, 60);
      expect(controller.state.entitlements['B'], isNull);
    },
  );
  test(
    'slow entitlement fetch cannot overwrite a newly delivered balance',
    () async {
      await controller.start();
      backend.loadWait = Completer();
      final loading = controller.refreshEntitlements('A');
      await gateway.send(purchase());
      backend.loadWait!.complete(
        const PurchaseEntitlements(accountId: 'A', coinBalance: 0),
      );
      await loading;
      expect(controller.state.entitlements['A']!.coinBalance, 60);
    },
  );
  test(
    'transient Apple query failure retries and returns real products',
    () async {
      gateway.queryFailures = 1;
      await controller.start();
      expect(gateway.queryCalls, 2);
      expect(controller.canBuy(AppleProduct.coins60), isTrue);
      expect(controller.state.message, isNull);
    },
  );
  test('failed refresh keeps products already obtained from Apple', () async {
    await controller.start();
    gateway.queryFailures = 3;
    await controller.reloadProducts();
    expect(gateway.queryCalls, 4);
    expect(controller.canBuy(AppleProduct.coins820), isTrue);
    await controller.buy(AppleProduct.coins820);
    expect(gateway.boughtId, 'youbanliao.coins.820');
  });
  test('failed cold query cannot buy; later refresh recovers', () async {
    gateway.queryFailures = 3;
    await controller.start();
    expect(controller.state.products, isEmpty);
    expect(controller.canBuy(AppleProduct.coins60), isFalse);
    await controller.reloadProducts();
    expect(controller.canBuy(AppleProduct.coins60), isTrue);
  });
  test('purchase retry stops if the business account changes', () async {
    gateway.results = [detail(AppleProduct.vip3)];
    await controller.start();
    gateway.queryWait = Completer<void>();
    gateway.results = [detail(AppleProduct.vip12)];

    final request = controller.requestPurchase(
      AppleProduct.vip12,
      isSelectionCurrent: () => true,
    );
    active = 'B';
    gateway.queryWait!.complete();
    await request;

    expect(gateway.boughtId, isNull);
    expect(controller.state.message, '登录账号已变化，请重新点击购买');
  });

  for (final recovered in [true, false]) {
    testWidgets('membership purchase retries missing product ($recovered)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      gateway.results = [detail(AppleProduct.vip3)];
      await tester.runAsync(controller.start);
      backend.environment = 'Sandbox';
      await tester.runAsync(() => controller.refreshEntitlements('A'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            applePurchaseControllerProvider.overrideWithValue(controller),
            authSessionProvider.overrideWith(
              (ref) async => const AuthSession('A', profileCompleted: true),
            ),
          ],
          child: ScreenUtilInit(
            designSize: const Size(375, 812),
            builder: (context, child) =>
                const MaterialApp(home: MembershipCenterPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('友伴聊 VIP'), findsOneWidget);
      expect(find.text('友伴聊 VIP（测试）'), findsNothing);
      final queriesBeforeTap = gateway.queryCalls;
      expect(queriesBeforeTap, 4); // Startup plus three page queries.
      expect(find.textContaining('App Store 未返回所选套餐'), findsOneWidget);
      expect(gateway.boughtId, isNull);
      gateway.queryWait = Completer<void>();
      gateway.results = recovered ? [detail(AppleProduct.vip12)] : [];

      await tester.tap(find.text('立即开通'));
      await tester.pump();
      expect(find.text('正在重新查询所选套餐…'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '处理中…'))
            .onPressed,
        isNull,
      );
      gateway.queryWait!.complete();
      await tester.pumpAndSettle();

      expect(gateway.queryCalls, queriesBeforeTap + (recovered ? 1 : 3));
      if (recovered) {
        expect(gateway.boughtId, AppleProduct.vip12.productId);
      } else {
        expect(gateway.boughtId, isNull);
        expect(find.textContaining('App Store 未返回所选套餐'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, '立即开通'))
              .onPressed,
          isNotNull,
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('membership loads a missing default plan before a tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    gateway.results = [detail(AppleProduct.vip3)];
    gateway.queryWait = Completer<void>();
    late Future<void> startup;
    await tester.runAsync(() async {
      startup = controller.start();
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applePurchaseControllerProvider.overrideWithValue(controller),
          authSessionProvider.overrideWith(
            (ref) async => const AuthSession('A', profileCompleted: true),
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (context, child) =>
              const MaterialApp(home: MembershipCenterPage()),
        ),
      ),
    );
    expect(controller.state.loading, isTrue);
    gateway.queuedResults.addAll([
      [detail(AppleProduct.vip3)], // Startup.
      [detail(AppleProduct.vip3)], // First query for the selected plan.
      [detail(AppleProduct.vip3), detail(AppleProduct.vip12)],
    ]);
    await tester.runAsync(() async {
      gateway.queryWait!.complete();
      await startup;
    });
    await tester.pumpAndSettle();

    expect(gateway.queryCalls, 3);
    expect(controller.canBuy(AppleProduct.vip12), isTrue);
    expect(gateway.boughtId, isNull);
    await tester.tap(find.text('立即开通'));
    await tester.pumpAndSettle();
    expect(gateway.boughtId, AppleProduct.vip12.productId);
    expect(gateway.queryCalls, 3);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('coin page displays Apple price and submits selected product', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(controller.start);
    backend.environment = 'Sandbox';
    await tester.runAsync(() => controller.refreshEntitlements('A'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applePurchaseControllerProvider.overrideWithValue(controller),
          authSessionProvider.overrideWith(
            (ref) async => const AuthSession('A', profileCompleted: true),
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (context, child) =>
              const MaterialApp(home: CoinRechargePage(balance: 0)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('金币余额'), findsOneWidget);
    expect(find.text('金币余额（测试）'), findsNothing);
    expect(gateway.queryCalls, greaterThanOrEqualTo(2));
    expect(find.text('HK\$88.00'), findsOneWidget);
    expect(find.text('¥80'), findsNothing);
    await tester.tap(find.text('HK\$88.00'));
    await tester.pump();
    await tester.tap(find.text('立即充值'));
    await tester.pumpAndSettle();
    expect(gateway.boughtId, 'youbanliao.coins.820');
    expect(find.text('处理中…'), findsOneWidget);
    await tester.runAsync(
      () => gateway.send(purchase(status: PurchaseStatus.canceled)),
    );
    await tester.pumpAndSettle();
    expect(find.text('已取消购买'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
