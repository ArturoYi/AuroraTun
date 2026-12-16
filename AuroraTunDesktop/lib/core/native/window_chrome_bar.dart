import 'dart:io' show Platform;

import 'package:nativeapi_flutter/nativeapi_flutter.dart'
    show TitleBarStyle, Window, DeviceInfo;

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;

/// 平台相关的窗口外观：标题栏高度、窗口控制按钮由系统还是应用绘制。
abstract class WindowChromeBar {
  const WindowChromeBar();

  /// 自定义标题栏高度，与系统窗口控制按钮所在标题栏高度一致。
  double get titleBarHeight;

  /// 是否保留系统窗口控制按钮；为 `false` 时由应用自绘。
  bool get usesNativeControlButtons;

  /// 隐藏系统标题栏，改用应用内自定义标题栏。
  void configure(Window window) {
    window.titleBarStyle = TitleBarStyle.hidden;
    // 必须在设置 titleBarStyle 之后，否则会被重置
    window.isWindowControlButtonsVisible = usesNativeControlButtons;
  }
}

/// macOS：保留系统红绿灯按钮。
class MacosWindowChrome extends WindowChromeBar {
  const MacosWindowChrome();

  /// Big Sur+ 标准标题栏高度，单位 pt。
  static const double standardTitleBarHeight = 28;

  @override
  double get titleBarHeight => standardTitleBarHeight;

  @override
  bool get usesNativeControlButtons => true;
}

/// Windows：隐藏系统窗口按钮，由标题栏自绘；高度随 Windows 版本适配。
class WindowsWindowChrome extends WindowChromeBar {
  const WindowsWindowChrome();

  /// Windows 11 窗口控制按钮所在标题栏高度，单位 px。
  static const double windows11TitleBarHeight = 32;

  /// Windows 10 窗口控制按钮所在标题栏高度，单位 px。
  static const double windows10TitleBarHeight = 28;

  /// Windows 11 起始内部版本号。
  static const int windows11MinBuild = 22000;

  @override
  double get titleBarHeight =>
      resolveTitleBarHeight(buildNumber: buildNumber, version: versionLabel);

  @override
  bool get usesNativeControlButtons => false;

  /// 按 Windows 版本解析标题栏高度。
  @visibleForTesting
  static double resolveTitleBarHeight({int? buildNumber, String? version}) =>
      isWindows11(buildNumber: buildNumber, version: version)
      ? windows11TitleBarHeight
      : windows10TitleBarHeight;

  /// 判断是否为 Windows 11 或更新版本。
  @visibleForTesting
  static bool isWindows11({int? buildNumber, String? version}) {
    if (buildNumber != null) {
      return buildNumber >= windows11MinBuild;
    }
    final label = version?.toLowerCase() ?? '';
    if (label.contains('windows 11')) return true;
    if (label.contains('windows 10')) return false;
    // 无法识别版本时按 Windows 11 处理，避免标题栏偏矮。
    return true;
  }

  /// 当前 Windows 内部版本号；非 Windows 或读取失败时为 `null`。
  static int? get buildNumber {
    if (kIsWeb || !Platform.isWindows) return null;
    return _cachedBuildNumber ??= _readBuildNumber();
  }

  /// 当前 Windows 版本描述，用于版本号读取失败时的兜底判断。
  static String? get versionLabel {
    if (kIsWeb || !Platform.isWindows) return null;
    try {
      return Platform.operatingSystemVersion;
    } catch (_) {
      return null;
    }
  }

  static int? _cachedBuildNumber;

  static int? _readBuildNumber() {
    try {
      final nativeBuild = parseBuildNumber(DeviceInfo.instance.getOsVersion());
      if (nativeBuild != null) return nativeBuild;
    } catch (_) {}
    try {
      return parseBuildNumber(Platform.operatingSystemVersion);
    } catch (_) {
      return null;
    }
  }

  /// 从 Windows 版本字符串中解析内部版本号。
  ///
  /// 支持 `10.0.22631` 与 `"Windows 11 Pro" 10.0 (Build 22631)` 两种格式。
  @visibleForTesting
  static int? parseBuildNumber(String? version) {
    if (version == null || version.isEmpty) return null;
    final buildMatch = RegExp(
      r'Build\s+(\d+)',
      caseSensitive: false,
    ).firstMatch(version);
    if (buildMatch != null) {
      return int.tryParse(buildMatch.group(1)!);
    }
    final parts = version.split('.');
    if (parts.length >= 3) {
      return int.tryParse(parts[2].split(RegExp(r'[^0-9]')).first);
    }
    return null;
  }
}
