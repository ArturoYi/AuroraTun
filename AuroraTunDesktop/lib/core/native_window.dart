import 'dart:ui' show Size;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart' show WidgetsBinding, WidgetsFlutterBinding;
import 'package:nativeapi_flutter/nativeapi_flutter.dart'
    show Application, SizeToNative, Window, WindowManager;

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
      window.minimumSize = minimumSize.toNative();
    });
  }

  /// 获取当前窗口；窗口尚未就绪或平台不支持时返回 `null`。
  static Window? get current {
    if (!isSupported) return null;
    return WindowManager.instance.getCurrent();
  }

  /// 立即设置当前窗口最小尺寸，返回是否设置成功。
  static bool setMinimumSize(Size size) {
    final window = current;
    if (window == null) return false;
    window.minimumSize = size.toNative();
    return true;
  }
}
