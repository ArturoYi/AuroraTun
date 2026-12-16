import 'package:aurora_tun_desktop/core/rust/frb_generated.dart';

export 'package:aurora_tun_desktop/core/rust/api/library_cache.dart';
export 'package:aurora_tun_desktop/core/rust/api/metadata.dart';

bool _ready = false;
Future<void>? _starting;

/// 加载 Rust 音频库。
///
/// 启动流程会调用。已经成功时立即返回；正在加载时等待同一次调用；失败后可以重试。
/// 在它完成之前调用 [readMetadata] 会抛出 [StateError]。
Future<void> initAudioMetadata() {
  if (_ready) return Future<void>.value();
  final starting = _starting;
  if (starting != null) return starting;
  final task = _start();
  _starting = task;
  return task;
}

Future<void> _start() async {
  try {
    await RustLib.init();
    _ready = true;
  } finally {
    _starting = null;
  }
}
