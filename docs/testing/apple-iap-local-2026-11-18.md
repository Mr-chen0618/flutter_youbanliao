# 2026-11-18 苹果本机支付验证

## 范围与当前结论

用户选择不接业务后端，使用 StoreKit 2 本机验证和本地权益账本。本轮实现见 [本机支付记录](../ui-structure/apple-iap-local-2026-11-18.md)，覆盖上轮等待后端而禁用付款的默认实现。已完成代码与本地自动化，实际 Sandbox 交易及原生桥接运行仍未验证；不能把 fake 验证器通过称为 Apple 验单通过。

环境：本地 macOS / 当前 Flutter、Dart 3.9.2；插件 in_app_purchase 3.2.3、in_app_purchase_storekit 0.4.8+1；iOS Runner bundle com.djhl.youbanliao，最低 15.6。无 Sandbox 账号登录、无实际扣款。

## 已执行

- `flutter test --no-pub test/local_purchase_fulfillment_test.dart test/apple_purchase_test.dart test/main_tabs_mock_test.dart --reporter expanded`：**38/38 通过**，有效证据 [flutter-test-final.log](apple-iap-local-2026-11-18/flutter-test-final.log)。首轮 [flutter-test.log](apple-iap-local-2026-11-18/flutter-test.log) 也为 38/38。包含新账本 12 项、原支付 14 项和主导航 12 项。
- 静态命令：`flutter analyze --no-pub lib/features/purchases lib/features/user/presentation/pages/profile_shop_page.dart test/local_purchase_fulfillment_test.dart test/apple_purchase_test.dart`。首次 [analyze-final.log](apple-iap-local-2026-11-18/analyze-final.log) 有一条括号样式 info，已修正；最终分析无问题，证据 [analyze-verified.log](apple-iap-local-2026-11-18/analyze-verified.log)。
- `flutter build ios --no-codesign --release --no-pub`：原生 StoreKit 验证桥接编译成功，首轮 118.8MB / Xcode 103.2 秒，证据 [build-ios.log](apple-iap-local-2026-11-18/build-ios.log)。最终 Dart/展示调整后重新编译成功，118.8MB / Xcode 45.2 秒，证据 [build-ios-final.log](apple-iap-local-2026-11-18/build-ios-final.log)。构建后仅补齐一处 Dart if 括号样式并完成最终静态分析，不涉及行为变化。
- `git diff --check`：通过。没有运行全量历史测试，不覆盖其他未提交模块。

新账本覆盖：账号 UUID 重启稳定、不同账号独立；金币与去重记录重启恢复；并发相同交易只发一次；不同购买累加；native verifier 拒绝时 purchased 不足以发放；未知 token 拒绝；迟到回调归属原账号；同号 Sandbox/Production 账本隔离；会员叠加及重放不延长；过期续购、月末和闰年；损坏账本不清空；原子保存失败不报成功且能重试。写入测试使用真实临时文件，验证器是 fake。

原支付/页面回归覆盖查询、选中档位、真实价格格式传递、缺失商品、取消/失败、等待状态、重复回调、完成失败重试、启动补查、账号切换及慢速权益读取保护。原测试中“server UUID”等名称保留上轮含义，当前 UUID 的真实来源已改为本地账本。既有 SVG filter 提示不属于新增支付资源。

## 未验证及限制

未执行原生桥接实际运行、六商品 Apple 真实查询、Sandbox 购买弹窗与系统确认、真正中断/杀进程补单、签名安装、跨设备、退款或时钟改变。Swift 的 verified 分支已源码核对和编译，但没有真实 Apple 交易执行证据。实际按 token 找回原账号和本机写入后再 finish 的整链，需要设备验收。

本机账本无法承诺卸载/换机恢复已消费权益；没有服务端账本、防篡改及账号同步。会员依赖本机时间；本机拒绝未验证或已撤销的待发放交易，但已发放权益的自动退款冲正未实现。专项协议链接仍待提供。旧后端契约保留作未来方案，不是当前支付的必需配置。

## 沙盒操作步骤

1. App Store Connect 确认上述六个 productId 均属于同一 App 和开发者账号，商品资料及价格已配置，付费协议有效；沙盒账号由用户准备，不需要发给 Agent 密码。
2. 使用已正确签名的开发版从 Xcode 安装到开启开发者模式的 iPhone，或使用 TestFlight。当前项目没有绑定本地 StoreKit 测试配置；此步骤用于测试 App Store Connect 的实际商品。
3. 开发签名版第一次尝试购买后，可按系统提示登录 Sandbox Apple Account；iOS 设置 → 开发者中的 Sandbox 账号选项也会出现。开发版不需要退出正常的 Apple 账号。确认购买系统界面为 Sandbox 环境，再继续。[Apple 沙盒准备与登录说明](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)
4. App 内登录当前业务账号 → 我的 → 金币充值；确认商品已加载、不再是参考价，逐档购买 60/320/820。成功后核对余额增加，测试余额标题带“测试”；取消时不能增加。商店价格以账号地区返回为准。
5. 我的 → 会员中心，分别购买 1/3/12 个月；核对会员有效期按日历月增加。它们是消耗型，不采用自动续期订阅的沙盒加速到期规则。
6. 关闭重启 App，确认余额和有效期保持；同一苹果交易重放不重复发放。测试断网/中断付款后恢复，存在待确认交易时点击“重试确认”。不要用清除 App 数据代替正常重启。
7. 切换 App 业务账号，核对另一账号没有前一账号的余额。支付过程中切换账号时，迟到交易只归原账号。不要把旧账号未知 token 的交易强行转给新账号。
8. 记录设备/iOS/签名或 TestFlight/商品/交易号/预期与实际结果；订单号和账号敏感资料脱敏。若查询失败先核对商品配置、地区、签名与网络，不能将参考价档位当成已连通商店。

下一步：由用户准备 Sandbox 账号后执行设备验收，补充真实交易结果和必要证据；原生桥接或沙盒不通过时按日志修复，不以构建成功替代交易成功。

## 2026-11-24 月度 VIP ID 定向验证

范围：月度 productId 改为 `youbanliao.vip.1month`，涉及 AppleProduct、apple_purchase_test.dart、NativePurchases.storekit 和 RunnerTests.swift；按用户提供的拼写修正，保留其他商品。

macOS 本地执行 `flutter test --no-pub test/apple_purchase_test.dart`：17/17 通过，包含六个精确商品 ID 查询和页面购买流程；验证器及商品为测试替身，不是 Apple 真实商品证据。首次受 SDK 缓存写入权限限制，授权重试后退出码 0。`git diff --check` 通过。已完成映射和定向测试；未执行 Swift 原生测试、iOS 构建、签名安装或真实沙盒查询/购买。下一步重新打包，在设备核对后台对应 ID 与类型及沙盒支付。

## 2026-12-21 审核反馈「立即开通」置灰排查

- 范围为审核反馈的会员中心。当前源码 `409cd42` 默认选中 12 个月。若 `ApplePurchaseController.canBuy` 返回 false，`profile_shop_page.dart` 将 `FilledButton.onPressed` 设为 null，按钮置灰且无法发起购买。加载、忙碌、StoreKit 不可用、业务会话无账号、补单失败或有未完成交易、选中商品缺失均可触发。当前 iOS 使用已配置的本机发放实现。
- 已完成源码定位与现有定向验证。Apple 商品查询只接收目录匹配的 StoreKit 2 消耗型商品。默认档 ID 为 `youbanliao.vip.12months`，若 Apple 未返回或商品类型不符，页面仍显示本地参考价，选中该档时不能购买。证据见 `profile_shop_page.dart:49/204/224/586`、`apple_purchase_controller.dart:105/158`、`apple_purchase_gateway.dart:44` 与 `test/apple_purchase_test.dart:162`。
- macOS 本机执行 `flutter test --no-pub test/apple_purchase_test.dart --reporter expanded`，17/17 通过，覆盖缺失商品、类型不符、商店不可用、查询失败后刷新及支付状态等替身场景。初次运行受 Flutter SDK 缓存写入限制，授权后成功。本次仅排查，未改业务代码。
- 未验证此次拒审的实际构建、App Store Connect 配置、真实沙盒查询与购买面板。当前工程 Bundle ID 为 `com.djhl.youbanliao`，12-08 盘点的历史 IPA 为 `com.djhl2026.youbanliao`，当前审核用包的身份尚未确认。下一步先按审核构建号核对包内 Bundle ID、对应 App 的三个 VIP Product ID、消耗型类型、资料及付费协议，再用匹配构建在 iPhone 沙盒验证三个档位与系统购买面板。若仍灰，采集 StoreKit 返回的商品 ID/类型、`notFoundIDs`、错误码及禁用条件，以区分查询失败与交易状态拦截。参考 [Apple TN3186](https://developer.apple.com/documentation/technotes/tn3186-troubleshooting-in-app-purchases-availability-in-the-sandbox)。

### 2026-12-21 补查沙盒可支付版本后的 Git 差异

- 按用户反馈，较早的构建曾实际完成沙盒支付，具体构建号、安装来源和档位暂未确认。从首次接入内购的 `704eb57` 对比至 `409cd42`，用 `git log -p`、`git show`、`git diff` 和 `git blame` 复核。商品查询、`canBuy`、交易恢复、StoreKit 网关、原生验单桥接及 Dart 内购依赖的声明版本未变。会员默认仍是 12 个月，3/12 个月商品 ID 沿用初版。
- `3166d67` 是内购目录及 iOS 签名的主要差异。将 1 个月 ID 从 `youbanliao.vip.1months` 改为 `youbanliao.vip.1month`，同步 RunnerTests 的本地 StoreKit 配置。该差异直接影响 1 个月档，缺单个商品不会屏蔽已返回的其他档。同提交将 Release/Profile 开发团队从 `378W9TQH54` 改成 `YM827A3V29`，并为 Debug/Release 显式配置自动签名与 Apple Development。工程 Bundle ID 未随该提交改变。另增本地账本每账号初始金币设置及充值协议/反馈入口。12-02 的 `9ce78b1` 增加 VIP 标记、双态入口及权益展示，购买按钮条件未变。
- 当前工程一直使用 `com.djhl.youbanliao`，已留证的历史 IPA 1.0.2 (4) 使用 `com.djhl2026.youbanliao`，并已含新版月度 ID。两者的差异在当前 Git 历史中没有对应的 Bundle ID 修改提交，具体打包来源以及是否为用户测通的旧包均未知。历史包证据见 [IPA 摘录](app-review-2519-2026-12-08/ipa-1.0.2-4-evidence.txt)。
- 已完成版本差异定位，未修改业务代码，未重复运行同一源码版本的 17 项测试，未执行旧包或审核包真机复现。下一步取得测通的版本与被拒的构建号或归档，对照包内 Bundle ID、签名团队和内购目录。如果仅 1 个月不可买，先对照单复数 ID。如果默认 12 个月也置灰，先对照签名身份及同一 App 下该商品的真实返回。

### 2026-12-21 补充审核内购环境

- 用户确认 11 月 25 日用 Sandbox Apple Account 完成过支付，具体构建、档位和安装来源仍待核对。Apple 官方说明 App Review 在沙盒环境评估内购，不产生真实扣款，内购无需事前审核通过。TestFlight 也使用沙盒，普通 Apple 账号可用于 TestFlight 测试，自建沙盒账号可用于访问额外测试控制。App 内业务账号用于进入页面和绑定权益。参考 [App Review 内购配置](https://developer.apple.com/help/app-review/before-submitting-for-review/configure-in-app-purchases/) 和 [StoreKit 沙盒测试](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)。
- 已确认 `apple_purchase_controller.dart:158` 不按 Apple 账号或交易环境类型限制按钮。系统确认面板依赖 StoreKit 返回当前档商品并允许发起购买。可在 UI 对商品暂缺提供重查和明确提示，真实付款仍由 StoreKit 发起。此轮仅核对官方资料及既有源码，未改业务行为，未执行测试、打包或真机购买。下一步用与被拒构建对应的 TestFlight 包验证默认 12 个月档的 StoreKit 返回及系统面板。

### 2026-12-21 审核内购环境与 11-25 沙盒结果补充

- 用户确认 11-25 使用 Sandbox Apple Account 完成支付，构建号、安装来源和购买档位尚未确认。将此记为用户提供的历史实测结果，范围限当时测试的构建与商品。
- [Apple 审核内购说明](https://developer.apple.com/help/app-review/before-submitting-for-review/configure-in-app-purchases/)明确 App Review 在沙盒中使用真实商品数据验证内购，开发者用于自测的 Sandbox Apple Account 与 App 内审核演示账号用途不同。当前 `canBuy` 读取的是本 App 的业务登录账号，没有按 Apple 账号类型限制。StoreKit 需要先返回选中档位对应的商品，才能发起该商品的购买并请求系统面板。
- 已完成官方说明及当前购买条件核对，未修改业务代码，未执行设备测试。下一步在与本次提审相同的 TestFlight 构建上，用普通 Apple Account 保持媒体与购买项目登录，使用 App 内审核账号，分别记录三个档位显示的价格及能否唤起系统面板。根据 [Apple 沙盒测试文档](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)，TestFlight 交易始终走沙盒，单独的 Sandbox Apple Account 用于访问沙盒测试控制项。若显示参考价，先确认 StoreKit 商品查询结果。

### 2026-12-21 会员按钮重查回归

- 已完成会员商品无法加载时的可点击重查及分原因提示，详见 [页面实现](../ui-structure/profile-membership-coins-2026-11-17.md#2026-12-21-会员按钮重查商品)。测试 `test/apple_purchase_test.dart` 新增真实页面入口下的重查恢复和仍缺失两个 Widget 用例，以及重查中业务账号变化的控制器用例。测试替身确认查询期间防重复点击，恢复后购买原套餐，缺失时提示且按钮可再次点击。
- macOS 本机执行 `flutter test --no-pub test/apple_purchase_test.dart test/local_purchase_fulfillment_test.dart --reporter expanded`，33/33 通过。对控制器、购买页、测试执行 `dart analyze` 无问题，`dart format --output=none --set-exit-if-changed` 与 `git diff --check` 通过。首轮控制器返回值编译失败，修正后重跑两份测试通过。
- 未执行打包、签名或 iPhone/TestFlight 真实 StoreKit 验证。下一步使用与提审匹配的 TestFlight 构建验证商品暂不可用时的提示与恢复后系统购买面板。StoreKit 商品配置和实际送审包的核对继续沿用前文。

- 用户补充 11-25 测通的包为 Ad Hoc 导出。源码核对确认当前提交的 `Runner.xcscheme` 的 ArchiveAction 使用 Release，购买页、内购控制器、iOS 支付装配与 Swift 桥未发现按 Debug/Release 切换支付的分支。Ad Hoc 与 App Store Connect 是可从归档选择的分发方式。旧 Ad Hoc 与当前审核是否使用同一归档、同一档位和相同 StoreKit 查询结果仍未验证。本次未改业务代码或执行设备测试。若需对照，从审核对应的归档重新导出 Ad Hoc，在真机用审核业务账号和沙盒测试默认 12 个月档，记录参考价、商品返回及面板结果。

### 2026-12-21 选中套餐自动补查回归

- 范围为只缺选中 VIP 套餐时的自动补查与人工重试。修改购买控制器、会员中心和 `test/apple_purchase_test.dart`。回归验证启动查询仍在进行时，页面等待查询结果后自动补查缺失的 12 个月档。自动找到商品仅恢复可购买状态，点击后才发起购买。持续缺失时有明确提示，按钮可再次点击开启一轮查询。
- macOS 本机执行 `flutter test --no-pub test/apple_purchase_test.dart test/local_purchase_fulfillment_test.dart --reporter expanded`，34/34 通过。首次运行的启动并发 Widget 用例等待在 Flutter 测试时钟内挂起，修正测试调度后完整重跑通过。定向静态分析、格式检查及 `git diff --check` 通过。
- 未打包或执行 iPhone 沙盒。下一步在匹配提审的真机构建中检查缺失档位是否自动补查、达到上限后是否可继续点击，以及商品恢复后能否唤起系统购买面板。

### 2026-12-21 Ad Hoc 真机安装排查

- 用户提供 Xcode 26.1.1 安装报错 `com.apple.dt.deviceprep -10`，前序错误为开发者磁盘映像挂载 `0xe8000108`。在 macOS 26.6 上核对该 Ad Hoc IPA，包体 Bundle ID 为 `com.djhl2026.youbanliao`，版本 1.0.2 (5)。嵌入描述文件未过期，仅含一个登记设备，与当前通过 USB 连接的测试 iPhone 一致。手机启用了开发者模式，CoreDevice 报告磁盘映像服务可用。
- 初次 `xcrun devicectl list devices` 等待 CoreDeviceService 初始化超时，随后设备查询成功。将原 IPA 的 `Payload/Runner.app` 解包到临时目录，通过 `xcrun devicectl device install app` 重试，同一包返回 `App installed`。已完成真机安装，未重新打包或修改业务代码。首次磁盘映像挂载失败的具体原因未确认。
- 未打开 App 或发起沙盒交易。下一步在该 iPhone 打开会员中心，按默认 12 个月档执行商品查询与购买面板检查，以继续前述拒审问题验证。

- 用户随后反馈，真机上的 Ad Hoc 1.0.2 (5) 已成功弹出 Apple 购买面板，未复现审核所述置灰。该结果由用户提供，所选档位、首次进入是否刷新、是否完成付款和本地发放尚未确认。用 Python `zipfile` 读取原 IPA 的 `App.framework/App`，对 UTF-8/UTF-16LE 检索找到 12 个月商品 ID 和旧版「部分商品暂不可购买，请稍后刷新」，未找到本轮新增的两条重查提示。该静态结果只能用于参考比对，未还原包的提交或完整行为。实际审核构建及审核时状态仍待核实。

### 2026-12-21 连续金币充值交易结束回归

- 用户报告旧 Ad Hoc 包连续两笔金币购买后显示「购买结果待确认」且按钮置灰，重启 App 后恢复。已对照应用控制器和安装的 `in_app_purchase_storekit 0.4.8+1` Swift 实现。该文案覆盖验单、持久化及交易结束失败。插件结束交易时从 `Transaction.all` 查询，找不到时不返回结果。当前内存的未完成交易受此类超时影响会禁用购买，重启重查 `Transaction.unfinished` 后可能恢复。旧包现场缺少分阶段日志，具体出错步骤未定位。
- 当前修复以 `Transaction.unfinished` 幂等结束已验证消耗型交易，忽略已经成功结束的同一签名交易的重复回调，复用验单、发放、持久化顺序。详见[实现记录](../ui-structure/apple-iap-local-2026-11-18.md#2026-12-21-连续充值后订单结束超时)。
- macOS 执行 `flutter test --no-pub test/apple_purchase_test.dart test/local_purchase_fulfillment_test.dart --reporter compact`，35/35 通过，新增场景覆盖两次连续购买、重复回调及第三次入口可用。定向 Dart 静态分析、格式检查及 `git diff --check` 通过。
- 历史本地 StoreKit 记录也出现过第一笔验单通过、紧接第二笔 `transaction_not_found`，来源为 [11-18 原生记录](submission-audit-2026-11-18/native-storekit-results.md)。当前桥接对未查到交易补查两次，分别等待 0.5 和 1 秒。已找到但 StoreKit 未验证或字段不匹配的交易仍按原规则拒绝。
- Xcode 26.1.1、iOS 26.1 iPhone 17 Pro Max 模拟器执行 `xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' -parallel-testing-enabled NO -only-testing:RunnerTests/RunnerTests/testRepeatedConsumableFinishesAreIdempotent CODE_SIGNING_ALLOWED=NO`，最终 1/1 通过。使用 `Product.purchase` 连续购买同一消耗型商品两次，分别通过原生桥验单，各重复调用结束两次均返回成功，且各笔订单不再出现在未完成序列。前两轮用 `SKTestSession.buyProduct` 生成的订单未稳定出现在运行中 App 查询的交易序列，原生用例失败，最终改为 App 使用的购买 API 后通过。证据为本机 `/private/tmp/youbanliao-iap-native-final.log` 和 `/private/tmp/youbanliao-iap-derived/Logs/Test/Test-Runner-2026.12.21_16-51-14-+0800.xcresult`。
- 未导出新版 IPA 或执行实际 Apple 沙盒。下一步用当前源码重新归档，保留原 App 安装和账本，在真机沙盒同一业务账号连续充值同一档三次，确认每笔只加一次金币、每次结束后按钮都恢复。

### 2026-12-21 标题文案回归

历史沙盒操作第 4 步的「测试余额标题带‘测试’」已更新为验收时查看系统购买面板中的环境，App 内只显示「金币余额」「友伴聊 VIP」。两条现有 Widget 流程加载 Sandbox 权益并断言该文案。macOS `flutter test --no-pub test/apple_purchase_test.dart test/local_purchase_fulfillment_test.dart --reporter expanded` 35/35 通过，定向 `dart analyze`、格式检查及 `git diff --check` 通过。未重新打包或在真机验证；随本轮内购修复归档后核对。

### 2026-12-21 原生直购与初始钱包回归

- 用户反馈 `fd764aa` 版仍在连续两笔后待确认，手动重试未恢复。另报告 10000 余额在首次充值后从 0 起算。已确认前一版依赖交易历史查询和内存旧回调，缺少对 StoreKit 的手动同步；初始赠币仅记在 Production 钱包。原现场的 StoreKit 错误码未知。
- 最终路径直接保留原生购买结果、核对原生验证状态、绑定账号并原子发放后结束订单。手动确认先重取 StoreKit 待处理数据，必要时同步一次，确认完成后清理同一环境的旧回调。消费、增长奖励和付费余额继续按交易环境隔离，各环境初次使用发一次初始金币。旧钱包字段见 [初始化约定](../data/initial-data.md#2026-12-21-内购钱包按环境初始化)。
- macOS 执行 `flutter test --no-pub test/apple_purchase_test.dart test/local_purchase_fulfillment_test.dart test/chat_gift_test.dart test/growth_repository_test.dart --reporter expanded`，44/44 通过。覆盖同档连买、同步后确认、旧更新归并、Sandbox 10000 → 10060 → 10120、旧账本已购及已扣除余额保留、重复交易只发一次、送礼和增长奖励。初轮 Dart 编译因旧钱包变量残留失败，修正后重跑通过。定向 Dart 分析、格式与 `git diff --check` 通过。Flutter 日志 `/private/tmp/youbanliao-coin-wallet-verified.log`。
- iOS 26.1 本地 StoreKit 模拟器定向测试 `RunnerTests/testRepeatedConsumableFinishesAreIdempotent` 最终 1/1 通过。使用最终 Swift 桥接连续直购同一金币商品两笔，验证两次原生交易结果，并为每笔重复调用结束确认无残留。证据 `/private/tmp/youbanliao-native-confirmation-final.log`。该轮在用户要求停止模拟器复测时已结束，之后未再启动模拟器。没有运行真机 Apple 沙盒。下一步由用户重新打包覆盖安装，真机连续充值同一档三次，并用原账号验证旧余额与手动补单。
