# 2026-12-29 项目 Flutter SDK 基线

- 范围与决策：项目统一使用本机 `use_flutter_ios` 对应的 Flutter 3.44.0（Dart 3.12.0）。`.fvmrc` 固定 FVM 版本，根 `pubspec.yaml` 将 Dart 基线更新为 `^3.12.0`，并要求 Flutter 至少 3.44.0。这样从鸿蒙 SDK 切回后，可以用项目声明核对当前 SDK。
- 已完成：更新 `.fvmrc`、`.gitignore`、根 `pubspec.yaml` 和 README 运行说明。保留 Flutter 工程创建时的迁移元数据及历史记录。本机其他 SDK 安装未涉及。
- 验证：`use_flutter_ios` 选中 `/opt/homebrew/share/flutter`。依次执行 `flutter pub get`、`flutter build ios --config-only --no-pub --no-codesign --debug --dart-define-from-file=env/dev.json` 和 `flutter assemble` 的 `debug_ios_bundle_flutter_assets` 目标，整体退出码 0。日志 `/tmp/flutter-344-project-verify.log`，产物 `/tmp/flutter-344-ios-assemble/App.framework/flutter_assets/kernel_blob.bin`。
- 本机组件：Xcode 26.1.1。 `xcodebuild -showsdks` 列出一个 iOS 26.x SDK 版本 26.1，提供 `iphoneos26.1` 和 `iphonesimulator26.1` 两个编译目标。`xcrun simctl list runtimes` 只列出 iOS 27.3 运行时，已安装的 iOS 26.x 模拟器运行时为零。
- 未完成与下一步：完整原生 Runner 编译、签名、安装及启动未验证，恢复 Xcode 的 iOS 平台可用性后再做真机验证。Android 和鸿蒙构建未执行。设备目的地错误见[真机记录](../testing/ios-device-launch-2026-12-29.md)。
