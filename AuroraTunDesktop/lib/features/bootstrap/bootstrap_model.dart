import 'package:aurora_tun_desktop/core/audio/audio_metadata.dart';
import 'package:aurora_tun_desktop/core/files/app_directory.dart';
import 'package:aurora_tun_desktop/core/files/app_paths.dart';
import 'package:aurora_tun_desktop/core/files/cache_folder_cleanup.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/objectbox_store.dart';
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
    final paths = _ref.read(appPathsLoaderProvider.future);
    await Future.wait([
      initAudioMetadata(),
      _ref.read(preferencesLoaderProvider.future),
      paths,
      _ref.read(objectBoxLoaderProvider.future),
    ]);
    await deleteUnsupportedCacheFiles(
      (await paths).directoryOf(AppDirectory.cachefolder),
    );
  }

  void reset() {
    _ref.invalidate(preferencesLoaderProvider);
    _ref.invalidate(appPathsLoaderProvider);
    _ref.invalidate(objectBoxLoaderProvider);
  }
}
