import 'auth_sign_in_test_helper.dart';
import 'dart:io';
import 'auth_test_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_app_framework/main.dart';
import 'package:flutter_app_framework/core/storage/mock_json_store.dart';
import 'package:flutter_app_framework/app/navigation/route_names.dart';
import 'package:flutter_app_framework/features/auth/data/mock/auth_mock_repository.dart';
import 'package:flutter_app_framework/features/auth/data/request-model/phone_login_request.dart';
import 'package:flutter_app_framework/features/auth/presentation/pages/auth_gate.dart';
import 'package:flutter_app_framework/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_app_framework/features/user/data/model/member_profile.dart';
import 'package:flutter_app_framework/features/user/presentation/pages/user_detail_page.dart';
import 'package:flutter_app_framework/shared/widgets/images/app_image.dart';

Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<AuthTestStore> loadAuthTestStore(WidgetTester tester) async {
  final seeds = (await tester.runAsync(() async {
    final result = <String, String>{};
    await for (final file in Directory('assets/mock').list(recursive: true)) {
      if (file is File && file.path.endsWith('.json')) {
        result[file.path.substring(12, file.path.length - 5)] = await file
            .readAsString();
      }
    }
    return result;
  }))!;
  return AuthTestStore(seeds);
}

void main() {
  testWidgets('review account restores missing demos into the messages list', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final store = await loadAuthTestStore(tester);
    final auth = AuthMockRepository(store, delay: Duration.zero);
    const phone = AuthMockRepository.reviewPhone;
    await tester.runAsync(() async {
      await auth.sendCode(phone);
      final session = await auth.login(const PhoneLoginRequest(phone, '8888'));
      // 模拟旧版本已登录但账号收件箱还没有演示会话。
      await store.write('accounts/${session.accountId}/messages/inbox', {
        'threads': [],
      });
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockJsonStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: const Application(startPage: AuthGate()),
      ),
    );
    await drain(tester);
    await dismissAutomaticSignIn(tester);
    await tester.tap(find.byKey(const ValueKey('main-tab-2')));
    await drain(tester);
    expect(find.text('海盐芝士'), findsOneWidget);
    expect(find.text('小满同学'), findsOneWidget);
    await tester.tap(find.text('小满同学'));
    await drain(tester);
    expect(find.text('【演示回复】你好，可以试试语音或视频通话。'), findsOneWidget);
  });

  testWidgets(
    'AuthGate restores account scope, detail routes keep scope, signout destroys stack',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 812);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('gate_nav_'),
      ))!;
      addTearDown(() => directory.delete(recursive: true));
      final store = await loadAuthTestStore(tester);
      final auth = AuthMockRepository(store, delay: Duration.zero);
      final session = await tester.runAsync(() async {
        await auth.sendCode('14444000003');
        final s = await auth.login(
          const PhoneLoginRequest('14444000003', '8888'),
        );
        await auth.completeProfile(
          s.accountId,
          MemberProfile(
            id: s.accountId,
            name: '导航测试用户',
            avatar: 'assets/mock/media/IMG025.jpg',
            signature: '',
            gender: '女',
            birthday: DateTime(2000),
            city: '深圳',
            interests: [],
            tags: [],
            following: 0,
            followers: 0,
            friends: 0,
          ),
        );
        return s;
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mockJsonStoreProvider.overrideWithValue(store),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: const Application(startPage: AuthGate()),
        ),
      );
      await drain(tester);
      expect(find.text('登录/注册'), findsNothing);
      await dismissAutomaticSignIn(tester);
      final sourceHero = find.byWidgetPredicate(
        (widget) =>
            widget is Hero && widget.tag == RouteNames.userDetail('U002'),
      );
      final avatar = tester
          .widget<AppImage>(
            find.descendant(of: sourceHero, matching: find.byType(AppImage)),
          )
          .src;
      await tester.tap(find.text('海盐芝士').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find
            .byWidgetPredicate(
              (widget) => widget is AppImage && widget.src == avatar,
            )
            .evaluate()
            .any(
              (element) =>
                  element.findAncestorWidgetOfExactType<Hero>() == null,
            ),
        isTrue,
      );
      await drain(tester);
      expect(find.byType(UserDetailPage), findsOneWidget);
      await tester.tap(find.byTooltip('返回').hitTestable().first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find
            .byWidgetPredicate(
              (widget) => widget is AppImage && widget.src == avatar,
            )
            .evaluate()
            .any(
              (element) =>
                  element.findAncestorWidgetOfExactType<Hero>() == null,
            ),
        isTrue,
      );
      await drain(tester);
      expect(sourceHero, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('main-tab-3')));
      await drain(tester);
      expect(find.text('导航测试用户'), findsOneWidget);
      expect(find.text('ID: ${session!.accountId}'), findsOneWidget);
      await tester.tap(find.text('编辑资料').hitTestable());
      await drain(tester);
      await tester.tap(find.text('昵称').hitTestable());
      await drain(tester);
      await tester.enterText(find.byType(TextField), '导航改名');
      await tester.tap(find.text('保存').hitTestable());
      await drain(tester);
      expect(find.text('导航改名'), findsOneWidget);
      await tester.pageBack();
      await drain(tester);
      await tester.scrollUntilVisible(
        find.text('设置'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await drain(tester);
      await tester.tap(find.text('设置').hitTestable());
      await drain(tester);
      await tester.tap(find.widgetWithText(FilledButton, '退出登录'));
      await drain(tester);
      expect(find.text('退出登录后，你将无法收到新的信息，确定要退出登录吗？'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '取消'));
      await drain(tester);
      expect(
        await tester.runAsync(() async => (await auth.restore())!.accountId),
        session.accountId,
      );
      await tester.tap(find.widgetWithText(FilledButton, '退出登录'));
      await drain(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, '退出登录'),
        ),
      );
      await drain(tester);
      expect(find.text('手机号登录'), findsOneWidget);
      expect(find.text('导航改名'), findsNothing);
      expect(find.byTooltip('返回').hitTestable(), findsNothing);
      expect(await tester.runAsync(auth.restore), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
