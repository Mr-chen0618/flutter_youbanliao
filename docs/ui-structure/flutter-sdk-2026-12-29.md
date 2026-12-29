# 2026-12-29 项目 Flutter SDK 基线

- 范围与决策：项目统一使用本机 `use_flutter_ios` 对应的 Flutter 3.44.0（Dart 3.12.0）。`.fvmrc` 固定 FVM 版本，根 `pubspec.yaml` 将 Dart 基线更新为 `^3.12.0`，并要求 Flutter 至少 3.44.0。这样从鸿蒙 SDK 切回后，可以用项目声明核对当前 SDK。
- 已完成：更新 `.fvmrc`、`.gitignore`、根 `pubspec.yaml` 和 README 运行说明。保留 Flutter 工程创建时的迁移元数据及历史记录。本机其他 SDK 安装未涉及。
- 验证：`use_flutter_ios` 选中 `/opt/homebrew/share/flutter`。依次执行 `flutter pub get`、`flutter build ios --config-only --no-pub --no-codesign --debug --dart-define-from-file=env/dev.json` 和 `flutter assemble` 的 `debug_ios_bundle_flutter_assets` 目标，整体退出码 0。日志 `/tmp/flutter-344-project-verify.log`，产物 `/tmp/flutter-344-ios-assemble/App.framework/flutter_assets/kernel_blob.bin`。
- 本机组件：Xcode 26.1.1。 `xcodebuild -showsdks` 列出一个 iOS 26.x SDK 版本 26.1，提供 `iphoneos26.1` 和 `iphonesimulator26.1` 两个编译目标。`xcrun simctl list runtimes` 只列出 iOS 27.3 运行时，已安装的 iOS 26.x 模拟器运行时为零。
- 未完成与下一步：完整原生 Runner 编译、签名、安装及启动未验证，恢复 Xcode 的 iOS 平台可用性后再做真机验证。Android 和鸿蒙构建未执行。设备目的地错误见[真机记录](../testing/ios-device-launch-2026-12-29.md)。

## ios-vest-team 三项目统一

- 范围：恋搭 `flutter_ios_lianda`、微撩 `flutter_ios_youbanliao2`、搭见 `ios_flutter_dajian` 的本地独立仓库。分别加入 `.fvmrc` 和根 `pubspec.yaml` 的 Flutter 3.44.0 / Dart 3.12.0 基线，并忽略本机 `.fvm/`。微撩的两个 Codemagic 工作流改用 Flutter 3.44.0，保留其现有 Xcode 26.1 配置。
- 本地验证：通过 `use_flutter_ios` 选中 Flutter 3.44.0，在三个项目分别执行 `flutter pub get`，全部退出码 0。恋搭和微撩的受版本控制依赖锁随解析更新；本机日志为 `/tmp/flutter_ios_lianda-flutter-344.log`、`/tmp/flutter_ios_youbanliao2-flutter-344.log`、`/tmp/ios_flutter_dajian-flutter-344.log`。
- 微撩的 Dart 依赖已刷新，只同步两份本机生成配置的 `FLUTTER_ROOT`。其业务、签名、原生工程等现有改动保留。恋搭、微撩、搭见各自的最低 iOS 版本维持 13.0、15.0、15.0。
- 未验证：三个独立项目的原生编译、Codemagic 构建与安装未执行；后续按各项目原有工作流验证。
- 补充验证：分别用现有 iPhoneOS SDK 执行 `flutter assemble` 的 `debug_ios_bundle_flutter_assets` 目标，三个项目的 Flutter Debug 编译阶段均通过。日志为 `/tmp/flutter_ios_lianda-flutter-344-assemble.log`、`/tmp/flutter_ios_youbanliao2-flutter-344-assemble.log`、`/tmp/ios_flutter_dajian-flutter-344-assemble.log`。
