import 'package:aurora_tun_desktop/core/storage/preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final bootstrapModelProvider = Provider<BootstrapModel>(
  BootstrapModel.new,
  name: 'bootstrapModelProvider',
);

/// 启动期的初始化任务。
///
/// 新的启动依赖（如隧道核心、日志）在 [initialize] 中等待，
/// 并在 [reset] 中一并失效，以便重试时重新执行。
class BootstrapModel {
  const BootstrapModel(this._ref);

  final Ref _ref;

  Future<void> initialize() async {
    await _ref.read(preferencesLoaderProvider.future);
  }

  void reset() {
    _ref.invalidate(preferencesLoaderProvider);
  }
}
