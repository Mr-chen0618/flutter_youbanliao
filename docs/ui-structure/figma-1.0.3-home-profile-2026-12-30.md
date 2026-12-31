# 2026-12-30 1.0.3 首页和他人主页

本轮从 `master` 的 `8f2486b` 创建本地分支 `temp/1.0.3`，实现 [1.2.1 差异清单](figma-1.2.1-audit-2026-12-29.md) 中的首页、他人主页。画板属于同一 Figma 区段，其中两个首页设计都选中了「推荐」。本轮将横排放在「推荐」，双列放在「友伴」，「新人」也使用横排，现有活动保留独立 Tab。分支名为迭代标识，应用包版本仍为仓库原配置。

## 数据和交互约定

- 推荐与友伴复用现有目录及城市筛选。新人按目录提供的 `isNewcomer` 标记筛选，当前种子无该数据。搜索页仍支持活动和用户。
- 他人主页默认「资料」，活动 Tab 展示约玩和发布活动，并保留直接邀约入口。活动卡读取真实 `eventTime` 时展示开始时间，只有旧 `time` 时沿用发布时间。[数据兼容说明](../data/initial-data.md#2026-12-30-首页新人和活动时间)
- 两种他人主页状态都继续采用 12 月 15 日提审整改后的「打招呼」和视频拨打门槛。本人主页继续提供原编辑入口。[12-15 审核整改](../testing/app-review-21-12-2026-12-15.md)
- `ProfilePage` 用同色 `Material` 承载列表绘制，修复 Flutter 3.44 中四栏壳提前挂载「我的」时触发的 `ListTile` 断言。修复后、新页面实现合入前，旧首页测试 15/15 通过。共用卡片在背景上方为内容提供透明 `Material`，使设置、编辑资料和发布动态等页面的 `ListTile` 反馈可见。

## 已实现

- 首页四 Tab、新搜索提示、横向分类胶囊、推荐横排和友伴双列。新版卡片继续使用账号目录里的照片及认证、在线状态，接入 Figma 挥手与双列认证图标。分类页与搜索结果仍用现有用户卡片。入口见 [HomePage](../../lib/features/home/presentation/pages/home_page.dart)，卡片见 [HomeDiscoveryRowCard 与 HomeDiscoveryGridCard](../../lib/features/home/presentation/widgets/home_discovery_card_widget.dart)。
- 他人主页分为资料和活动。资料态展示基本资料、兴趣和动态，动态卡补充作者信息，图片下显示实际发布时间，操作依次为更多、点赞、评论。活动态复用轮播、发布列表和邀约入口。入口见 [UserDetailPage](../../lib/features/user/presentation/pages/user_detail_page.dart)，切换见 [PeerProfileSectionTabs](../../lib/features/user/presentation/widgets/peer_profile_section_tabs.dart)。

## 测试与剩余事项

[独立回归](../testing/figma-1.2.1-regression-2026-12-30.md)全量 163 项通过、5 项失败。相同 5 项在隔离的基线加 Material 兼容修复上复现，本次首页和他人主页专项用例均通过。Flutter 3.44.0 下 `flutter analyze --no-pub --no-fatal-infos lib test` 通过，27 条 info，零 error、warning。变更 Dart 文件格式和 `git diff --check` 通过。Xcode 26.1.1 下 `flutter build ios --simulator --debug --no-pub --dart-define-from-file=env/dev.json` 通过，产物为 `build/ios/iphonesimulator/Runner.app`。

[独立回归记录](../testing/figma-1.2.1-regression-2026-12-30.md)跟踪入口、三种测试尺寸、新人兼容、资料和活动切换、动态、活动时间和既有通讯门槛。本轮仍需真实目录提供新人标记及活动结束时间。约玩副标题、动态相对时间均依赖实际分组和时间数据，现有种子缺少这些字段时跳过对应内容。

iPhone 17（iOS 26.1）独立模拟器安装及启动至欢迎页通过。登录后的原生视觉和真机验收待执行，后续按回归报告的设备用例核对。[启动截图](../testing/figma-1.2.1-regression-2026-12-30/ios-simulator-launch.png)

## 2026-12-30 首页移除友伴，新人改为双列

按后续要求，首页切换为「推荐 / 新人 / 活动」，把原友伴的双列大图卡移到新人。推荐继续使用横排。`HomeNotifier` 在当前城市的推荐数据加载或刷新成功后，从打乱顺序的推荐用户中最多取 6 人。切换 Tab、返回详情和重建页面时保留本次结果，推荐原有排序继续保留。人数不足时全量展示，空目录展示「暂无新人」。[数据约定](../data/initial-data.md#2026-12-30-新人改为推荐目录抽样)

涉及 `HomePage`、`HomeFeedKindEnum`、`HomeNotifier`、`HomeState` 和已有首页回归用例。设备视觉仍待验证，下一步可在 iOS 上切换推荐与新人并下拉刷新，确认双列及底栏安全区。

Flutter 3.44.0 下 `flutter test --no-pub --reporter expanded test/home_page_test.dart` 通过 18/18，覆盖三种屏幕尺寸、抽样上限、切换时保留顺序及空态。日志为 `/tmp/flutter-ios-app-newcomers-2026-12-30.log`。首页与测试文件定向 Dart 静态分析无问题，格式和 `git diff --check` 通过。未运行 iOS 构建或设备测试。

### 2026-12-30 新人头像和在线标识

新人双列大图改用推荐用户的 `avatar`。每次成功加载或刷新时，`HomeNotifier` 随抽样为每张新人卡随机决定是否显示「在线」。结果随名单保留，推荐目录的在线状态和顺序沿用原数据。涉及 `HomeDiscoveryGridCard`、`HomeNotifier` 和 `HomeCompanionModel.copyWith`，使用现有字段，无数据迁移。下一步在 iOS 上打开新人 Tab，核对头像裁剪和在线标识位置。

Flutter 3.44.0 下 `flutter test --no-pub --reporter expanded test/home_page_test.dart` 通过 18/18，覆盖三种屏幕尺寸下的头像和标识渲染，以及切换后保留样本和标识。日志为 `/tmp/flutter-ios-app-newcomer-avatar-2026-12-30.log`。`git diff --check` 通过。本次未执行 iOS 构建或设备测试。

后续已将工作区版本构建、覆盖安装并启动到 iPhone 17（iOS 26.1）「友伴聊 1.0.3 QA」，首页正常显示。构建和启动日志为 `/tmp/flutter-ios-app-newcomer-avatar-simulator.log`，首页截图为 `/tmp/flutter-ios-app-newcomer-avatar-simulator.png`。新人 Tab 设备视觉仍待核对。

## 2026-12-30 首页第一批交互动效

- 首页 Tab 选中装饰滑动，列表短淡入，按 Tab 记住滚动位置。推荐和新人的当前名单、次序及滚动位置在来回切换时保留。
- 从推荐、新人卡进入他人主页时，以头像连到详情封面。首页活动卡用活动图连到活动封面。详情加载时先用来源图提供转场目标，返回时收回可见源卡。登录后的独立导航器使用自己的 `HeroController`，原生页面转场沿用现有配置，其他详情入口继续兼容原 ID 参数。从首页进入时先展示来源头像，仍可点击相册缩略图切换。
- 打招呼、关注、报名等按钮按下轻缩，成功时根据实际结果提示或更新状态。主页发招呼成功显示勾选；关注和报名状态文案交叉淡入淡出。开启减少动态效果时，跳过共享图片位移和按钮缩放，Tab 内容改用短淡入。

Flutter 3.44.0 下，`flutter test --no-pub --reporter expanded test/home_page_test.dart test/activity_join_guard_test.dart` 19/19 通过，`test/auth_gate_navigation_test.dart` 2/2 通过。登录流程用例在动画中间帧验证推入和返回时的图片都进入转场浮层。日志分别为 `/tmp/flutter-ios-app-first-motion-test.log` 与 `/tmp/flutter-ios-app-first-motion-auth-test.log`。

改动文件定向 `dart analyze`、格式检查及 `git diff --check` 通过。最终 Debug 包已构建并覆盖安装到 iPhone 17（iOS 26.1）「友伴聊 1.0.3 QA」，确认进入首页。证据为 `/tmp/flutter-ios-app-first-motion-build-final.log`、`/tmp/flutter-ios-app-first-motion-launch.log` 及 `/tmp/flutter-ios-app-first-motion-home.png`。当前已完成首批实现及自动化验证。模拟器只做启动确认，下一步体验首页切换、进入详情再返回；真机触感和视觉手感仍待验证。

### 2026-12-31 当前分支提交前回归

使用 Flutter 3.44.0 执行 `flutter test --no-pub test/auth_gate_navigation_test.dart test/home_page_test.dart test/main_tabs_mock_test.dart`，32 通过、2 失败。失败为招呼发送后的消息预览缺失和「我的动态」入口缺失，与[较早的隔离基线记录](../testing/figma-1.2.1-regression-2026-12-30.md)一致。原始日志 `/tmp/youbanliao-temp-103-push-tests.log`。本轮只提交当前分支变更，两个已知失败留待后续排查。
