# 眠迹

一个使用 Flutter 和 SQLite 的本地睡眠记录应用，支持 Linux 桌面与 Android。

## 已实现

- 记录上床、放下手机、手环入睡、手环醒来四个时间点
- 记录自然醒、七项 A/B/C 睡眠后指标、补充说明
- 自动计算手环正式睡眠时长、在床时间和综合评分
- 历史记录查看、编辑和删除
- 最近 14 条记录的睡眠趋势、自然醒比例、综合等级和指标分布
- 所有数据仅保存在本机 SQLite 数据库

Linux 数据库默认位于：

```text
${XDG_DATA_HOME:-$HOME/.local/share}/sleeptracker/sleep_tracker.db
```

Android 数据库由 `sqflite` 保存在应用的私有数据库目录。

## 开发环境

仓库提供 `shell.nix`，会自动准备 Flutter、SQLite 和 Linux 桌面构建依赖：

```bash
nix-shell
flutter pub get
flutter run -d linux
```

Android 使用单独的 `android-shell.nix`（参考同机 `../aitally` 的构建方式），包含 Android SDK 36、NDK 28、JDK 21 及 Gradle 镜像配置：

```bash
nix-shell android-shell.nix
flutter build apk --debug
```

只使用临时环境也可以：

```bash
nix-shell -p flutter sqlite --run 'flutter run -d linux'
```

## 检查与构建

```bash
nix-shell --run 'flutter analyze'
nix-shell --run 'flutter test'
nix-shell --run 'flutter build linux --release'
nix-shell android-shell.nix --run 'flutter build apk --debug'
```

Linux 构建产物位于 `build/linux/x64/release/bundle/`。
构建后使用仓库内启动脚本运行，脚本会定位随包 SQLite 动态库：

```bash
./run-linux.sh
```

Android debug/release APK 分别位于 `build/app/outputs/flutter-apk/app-debug.apk` 和
`build/app/outputs/flutter-apk/app-release.apk`。连接开启 USB 调试的 Android 设备后可运行：

```bash
nix-shell android-shell.nix --run 'flutter devices'
nix-shell android-shell.nix --run 'flutter run -d <device-id>'
```

也可直接安装构建好的 APK：

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

当前 Nixpkgs Flutter 3.47.4 包装器在系统清理 `/tmp` 后可能无法重新编译其内部 Gradle
工具工程。`android/settings.gradle.kts` 因此包含仓库内
`tool/flutter_tools_gradle` 兼容工程，使用同一个 SDK 构建出的 Flutter Gradle
插件 jar。升级 Flutter 后应同时更新该 jar。

release APK 目前使用 Flutter 模板的 debug 签名，适合本机安装验证；正式分发前需要配置自己的签名。
