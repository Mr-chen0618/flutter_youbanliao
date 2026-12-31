# 2026-12-29 iPhone 启动排查

- 范围：当前工作区的 Runner Debug 真机编译和启动，使用 `env/dev.json`。
- 原始错误：Xcode DerivedData 最新失败记录显示 `kernel_snapshot_program` 编译引用了 `ohos/flutter_flutter/packages/flutter`，其中 `SemanticsFlags` 接口与当前 `dart:ui` 不一致，随后报 `PhaseScriptExecution`。
- 已完成：使用 `/Users/tabier/flutter_sdk/flutter/bin/flutter` 解析依赖，并运行 `flutter build ios --config-only --no-pub --debug --dart-define-from-file=env/dev.json`，退出码 0。`.dart_tool/package_config.json` 和 `ios/Flutter/Generated.xcconfig` 已指向同一 SDK。
- 验证：Xcode 26.1.1 下，`flutter run` 选中检测到的 iOS 27.2.1 iPhone，但 Xcode 将目的地标记为不可用并提示缺少 iOS 26.1 平台组件。`flutter build ios --debug --no-codesign --no-pub --dart-define-from-file=env/dev.json` 对通用 iOS 目的地也报相同错误。当前机器临时日志分别为 `/tmp/flutter-ios-device-run.log` 和 `/tmp/flutter-ios-verify.log`。
- 未完成、未验证：尚未通过完整编译，SDK 对齐后的编译结果和真机启动待验。下一步在 Xcode Settings → Components 恢复 iOS 平台可用性，再用标准 Flutter SDK 重跑。若设备仍不可用，检查 Xcode 对手机系统版本的支持。

## 切回 use_flutter_ios

- 按用户要求停止 iOS 26.1 组件下载和排队的真机部署。下载日志 `/tmp/flutter-ios-platform-default.log`。
- `use_flutter_ios` 选中 `/opt/homebrew/share/flutter`（Flutter 3.44.0、Dart 3.12.0）。在同一个切换后的 shell 中运行 `flutter pub get` 与 `flutter build ios --config-only --no-pub --debug --dart-define-from-file=env/dev.json`，依赖配置、Xcode 生成配置和环境脚本均指向该 SDK。新终端仍沿用原有默认环境。
- 使用现有 `xcrun --sdk iphoneos --show-sdk-path` 提供的 SDK 路径执行 `flutter assemble` 的 `debug_ios_bundle_flutter_assets` 目标，通过并生成 `/tmp/flutter-ios-selected-assemble/App.framework/flutter_assets/kernel_blob.bin`。日志 `/tmp/flutter-ios-selected-assemble.log`。覆盖此前出错的 Flutter 编译阶段。
- Runner 原生编译、签名安装和启动仍待验证。跨鸿蒙/iOS SDK 切换后，先刷新依赖和 iOS 生成配置再从 Xcode 启动，避免上一套 SDK 留下的配置被复用。

## 触发真机运行

- 在 `use_flutter_ios` 选中的 Flutter 3.44.0 下刷新依赖并运行 Debug。iPhone 14 Pro 已配对但 Flutter 一直等待连接，随后停止该次尝试。CoreDevice 列表中 iPhone 11 在线，因此对该设备执行 `flutter run --device-timeout=15 --no-pub --no-resident -d 00008030-001C593C21D2802E --dart-define-from-file=env/dev.json`。
- iPhone 11 的构建退出码 1。Xcode 仍将真机标记为不可用并提示缺少 iOS 26.1 平台组件，未安装应用。日志 `/tmp/flutter-ios-trigger-connected.log`。恢复平台组件后可用相同 SDK 和命令重试。

## 安装 iOS 26.1 组件并用 Xcode 构建 iPhone 11

- 续传组件后，下载器在注册阶段报告 Code 32。随后用 `xcrun simctl list runtimes` 和 `xcrun simctl runtime list` 复查，iOS 26.1（23B86）已登记，镜像状态为 Ready。日志 `/tmp/flutter-ios-platform-install.log`。
- 用 `xcodebuild` 对当前连接的 iPhone 11 构建 Runner Debug 成功，`xcrun devicectl device install app` 安装 `com.djhl.youbanliao` 成功。构建和安装日志分别为 `/tmp/flutter-ios-11-build.log`、`/tmp/flutter-ios-11-install.log`。
- 启动被手机的安全检查拒绝（`/tmp/flutter-ios-11-launch.log`）。本机严格签名校验通过，描述文件未过期且包含 iPhone 11，并授权调试。待在设备上确认开发者信任提示后重试启动。
- 后续复验：设备报告开发者模式已开启且 DDI 可用。再次执行 `xcrun devicectl device process launch` 成功（`/tmp/flutter-ios-11-launch-retry.log`），`device info processes` 确认 Runner 正在 iPhone 11 上运行（PID 6084）。先前的启动拒绝已解除；具体解除原因未验证，未执行页面或业务回归。

## 启动页卡住后的 Release 复验

- 冷启动上一轮 Debug 包并接入控制台，复现 `Cannot create a FlutterEngine instance in debug mode without Flutter tooling or Xcode`（`/tmp/flutter-ios11-startup-console.log`）。此前的进程存在仅说明 iOS 已启动 Runner；该 Debug 包由 `devicectl` 独立启动，未附加调试器，Flutter 引擎未启动。
- 使用 `xcodebuild` 的 Runner Release 配置重新构建，`BUILD SUCCEEDED`。`devicectl` 覆盖安装后独立启动成功；观察 20 秒未出现原先的引擎错误，控制台观察超时结束后复查 Release Runner 进程仍在运行（PID 6208）。日志 `/tmp/flutter-ios11-release-build.log`、`/tmp/flutter-ios11-release-install.log`、`/tmp/flutter-ios11-release-console.log`。
- 未验证：未直接看到手机屏幕，欢迎页、登录页或首页的实际显示与交互待设备确认。若 Release 仍停留在启动屏，下一步继续采集首帧和初始化日志。

## 修复 Dart 启动顺序并确认界面

- Release 首次替换后用户仍报告卡在启动页。本轮核对实际 Dart defines 为 `ENV=dev`、`ENABLE_UME=true`，定位到 UME 的 Dio Inspector 在 `runApp` 之前读取尚未初始化的全局 Dio。改用应用容器中的 `dioProvider` 取得实例。
- `flutter test --no-pub test/application_startup_page_test.dart` 通过 2/2，见 `/tmp/flutter-ios11-startup-tests.log`。Xcode Release 构建成功，覆盖安装并启动成功，见 `/tmp/flutter-ios11-startup-fix-build.log` 和 `/tmp/flutter-ios11-startup-fix-install.log`。
- 本机 LLDB 未读到首帧属性，设备画面由用户独立确认。用户报告修复版已离开启动页，进入登录页或首页。其他页面和业务未验证。

## 2026-12-31 Personal Team Release 关闭 UME

- 范围：从 `temp/1.0.3` 当前工作区构建本机测试包。Runner 成品版本为 `1.0.2 (3)`。
- 配置：使用 Flutter 3.44.0，在临时的 dev JSON 副本内写入 `ENABLE_UME=false`，通过 `flutter build ios --config-only --release` 生成 Xcode 配置。确认 `DART_DEFINES` 内仅有一项 `ENABLE_UME=false`。仓库环境配置和用户现有改动保留。
- 验证：`xcodebuild` 的 Runner Release 构建成功。使用现有 Personal Team 的 Apple Development 签名，严格签名校验通过，描述文件包含 iPhone 11。用 `devicectl` 覆盖安装、独立启动并确认新安装路径的 Runner 进程（PID 8401）。
- 证据：`/tmp/youbanliao-no-ume-config.log`、`/tmp/youbanliao-no-ume-build.log`、`/tmp/youbanliao-no-ume-install.log`、`/tmp/youbanliao-no-ume-launch.log`。
- 待确认：进入应用后的屏幕和 UME 浮标隐藏由手机端目视验收。未执行页面或业务回归。
- 手机端验收：用户确认已进入应用，Flutter 浮标已隐藏。
