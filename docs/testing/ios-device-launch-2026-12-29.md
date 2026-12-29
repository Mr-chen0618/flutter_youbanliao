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
