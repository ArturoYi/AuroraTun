import 'dart:ui' show Size, VoidCallback;

import 'package:aurora_tun_desktop/core/native/window_chrome_bar.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart'
    show WidgetsBinding, WidgetsFlutterBinding;
import 'package:nativeapi_flutter/nativeapi_flutter.dart';

export 'package:nativeapi_flutter/nativeapi_flutter.dart'
    show DragToMoveArea, MaximizeButtonArea;

/// 桌面窗口操作的封装层。
///
/// 业务代码只依赖这里，不直接引用 `nativeapi_flutter`。
/// 平台差异见 [WindowChromeBar] 的各平台实现。
/// 非桌面平台（Web / 移动端）调用会被安全忽略。
class NativeWindow {
  const NativeWindow._();

  /// 默认窗口最小尺寸，可在启动时覆盖。
  static const Size defaultMinimumSize = Size(960, 640);

  /// 当前平台的窗口外观实现；非桌面平台为 `null`。
  static WindowChromeBar? get chrome {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.macOS => const MacosWindowChrome(),
      // Linux 暂沿用 Windows 的自绘按钮方案
      TargetPlatform.windows ||
      TargetPlatform.linux => const WindowsWindowChrome(),
      _ => null,
    };
  }

  /// 当前平台是否支持原生窗口操作。
  static bool get isSupported => chrome != null;

  /// 是否保留系统窗口控制按钮（macOS 红绿灯）。
  static bool get usesNativeControlButtons =>
      chrome?.usesNativeControlButtons ?? false;

  /// 是否由标题栏自绘窗口控制按钮（Windows / Linux）。
  static bool get usesCustomControlButtons =>
      chrome?.usesNativeControlButtons == false;

  /// 自定义标题栏高度，按当前平台窗口控制按钮所在标题栏高度适配。
  static double get titleBarHeight =>
      chrome?.titleBarHeight ?? WindowsWindowChrome.windows11TitleBarHeight;

  /// 初始化窗口约束。
  ///
  /// 应在 [WidgetsFlutterBinding.ensureInitialized] 之后、[runApp] 之前调用。
  /// 窗口在首帧后才可用，因此实际设置放到首帧回调中执行。
  static void initialize({Size minimumSize = defaultMinimumSize}) {
    final chrome = NativeWindow.chrome;
    if (chrome == null) return;

    // 触发 native runtime 初始化（Windows 上需要构造 Application 单例）。
    Application.instance.isRunning();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final window = current;
      if (window == null) return;
      window.minimumSize = minimumSize.toNative();
      chrome.configure(window);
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
