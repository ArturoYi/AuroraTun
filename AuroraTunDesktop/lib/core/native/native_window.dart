import 'dart:io' show Platform;
import 'dart:ui' show Size, VoidCallback;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:flutter/widgets.dart'
    show WidgetsBinding, WidgetsFlutterBinding;
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

export 'package:nativeapi_flutter/nativeapi_flutter.dart'
    show DragToMoveArea, MaximizeButtonArea;

/// 桌面窗口操作的封装层。
///
/// 业务代码只依赖这里，不直接引用 `nativeapi_flutter`。
/// 非桌面平台（Web / 移动端）调用会被安全忽略。
class NativeWindow {
  const NativeWindow._();

  /// 默认窗口最小尺寸，可在启动时覆盖。
  static const Size defaultMinimumSize = Size(960, 640);

  /// 当前平台是否支持原生窗口操作。
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  /// macOS 保留系统红绿灯按钮，其余平台由应用自绘窗口按钮。
  static bool get usesNativeControlButtons =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// Windows / Linux 隐藏系统窗口按钮，改由标题栏自绘。
  static bool get usesCustomControlButtons =>
      isSupported && !usesNativeControlButtons;

  /// macOS Big Sur+ 标准标题栏高度，单位 pt。
  static const double macTitleBarHeight = 28;

  /// Windows 11 窗口控制按钮所在标题栏高度，单位 px。
  static const double windows11TitleBarHeight = 32;

  /// Windows 10 窗口控制按钮所在标题栏高度，单位 px。
  static const double windows10TitleBarHeight = 28;

  /// Windows 11 起始内部版本号。
  static const int windows11MinBuild = 22000;

  /// 自定义标题栏高度，按当前平台窗口控制按钮所在标题栏高度适配。
  static double get titleBarHeight => resolveTitleBarHeight(
    platform: defaultTargetPlatform,
    windowsBuildNumber: defaultTargetPlatform == TargetPlatform.windows
        ? windowsBuildNumber
        : null,
    windowsVersion: defaultTargetPlatform == TargetPlatform.windows
        ? windowsVersionLabel
        : null,
  );

  /// 按平台与 Windows 版本解析标题栏高度。
  @visibleForTesting
  static double resolveTitleBarHeight({
    required TargetPlatform platform,
    int? windowsBuildNumber,
    String? windowsVersion,
  }) {
    switch (platform) {
      case TargetPlatform.macOS:
        return macTitleBarHeight;
      case TargetPlatform.windows:
        return isWindows11(
              buildNumber: windowsBuildNumber,
              version: windowsVersion,
            )
            ? windows11TitleBarHeight
            : windows10TitleBarHeight;
      default:
        return windows11TitleBarHeight;
    }
  }

  /// 判断当前 Windows 是否为 Windows 11 或更新版本。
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
  static int? get windowsBuildNumber {
    if (kIsWeb || !Platform.isWindows) return null;
    return _cachedWindowsBuildNumber ??= _readWindowsBuildNumber();
  }

  /// 当前 Windows 版本描述，用于版本号读取失败时的兜底判断。
  static String? get windowsVersionLabel {
    if (kIsWeb || !Platform.isWindows) return null;
    try {
      return Platform.operatingSystemVersion;
    } catch (_) {
      return null;
    }
  }

  static int? _cachedWindowsBuildNumber;

  static int? _readWindowsBuildNumber() {
    try {
      final nativeVersion = DeviceInfo.instance.getOsVersion();
      final nativeBuild = parseWindowsBuildNumber(nativeVersion);
      if (nativeBuild != null) return nativeBuild;
    } catch (_) {}
    try {
      return parseWindowsBuildNumber(Platform.operatingSystemVersion);
    } catch (_) {
      return null;
    }
  }

  /// 从 Windows 版本字符串中解析内部版本号。
  ///
  /// 支持 `10.0.22631` 与 `"Windows 11 Pro" 10.0 (Build 22631)` 两种格式。
  @visibleForTesting
  static int? parseWindowsBuildNumber(String? version) {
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

  /// 初始化窗口约束。
  ///
  /// 应在 [WidgetsFlutterBinding.ensureInitialized] 之后、[runApp] 之前调用。
  /// 窗口在首帧后才可用，因此实际设置放到首帧回调中执行。
  static void initialize({Size minimumSize = defaultMinimumSize}) {
    if (!isSupported) return;

    // 触发 native runtime 初始化（Windows 上需要构造 Application 单例）。
    Application.instance.isRunning();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final window = current;
      if (window == null) return;
      // 设置窗口最小尺寸
      window.minimumSize = minimumSize.toNative();
      // 隐藏系统标题栏，改用应用内自定义标题栏
      window.titleBarStyle = TitleBarStyle.hidden;
      // 必须在设置 titleBarStyle 之后，否则会被重置
      // macOS 重新显示红绿灯；Windows 保持系统按钮隐藏
      window.isWindowControlButtonsVisible = usesNativeControlButtons;
    });
  }

  static bool get isMaximized => current?.isMaximized ?? false;

  static void minimize() => current?.minimize();

  static void toggleMaximize() {
    final window = current;
    if (window == null) return;
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
  }

  static void close() => current?.close();

  /// 监听窗口最大化状态变化，返回取消监听的回调。
  static VoidCallback addMaximizedListener(
    void Function(bool isMaximized) onChanged,
  ) {
    final window = current;
    if (window == null) return () {};
    final listenerId = window.addListener((event) {
      if (event is WindowMaximizedEvent ||
          event is WindowRestoredEvent ||
          event is WindowResizedEvent) {
        onChanged(window.isMaximized);
      }
    });
    return () => window.removeListener(listenerId);
  }

  /// 获取当前窗口；窗口尚未就绪或平台不支持时返回 `null`。
  static Window? get current {
    if (!isSupported) return null;
    try {
      return WindowManager.instance.getCurrent();
    } catch (_) {
      return null;
    }
  }

  /// 立即设置当前窗口最小尺寸，返回是否设置成功。
  static bool setMinimumSize(Size size) {
    final window = current;
    if (window == null) return false;
    window.minimumSize = size.toNative();
    return true;
  }
}
