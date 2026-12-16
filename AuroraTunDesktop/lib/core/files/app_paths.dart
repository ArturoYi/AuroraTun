import 'dart:io';

import 'package:aurora_tun_desktop/core/files/app_directory.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 异步解析平台目录，由启动流程（`BootstrapModel`）等待其完成。
///
/// 关闭自动重试：失败应交给启动页展示并由用户手动重试。
final appPathsLoaderProvider = FutureProvider<AppPaths>(
  (ref) async {
    final paths = await AppPaths.resolve();
    await paths.ensurePersistentDirectories();
    return paths;
  },
  retry: (_, _) => null,
  name: 'appPathsLoaderProvider',
);

/// 对 path_provider 的封装：业务代码只与 [AppDirectory] 打交道，
/// 不直接拼接平台路径。
final class AppPaths {
  const AppPaths({required this.supportRoot});

  /// 读取当前平台的支持目录。
  static Future<AppPaths> resolve() async {
    final support = await getApplicationSupportDirectory();
    return AppPaths(supportRoot: support.path);
  }

  final String supportRoot;

  /// [root] 在当前平台上的绝对路径。
  String rootOf(AppRoot root) => switch (root) {
    AppRoot.support => supportRoot,
  };

  /// [directory] 在当前平台上的绝对路径（不保证已存在）。
  String directoryOf(AppDirectory directory) =>
      p.joinAll([rootOf(directory.root), ...directory.segments]);

  /// 确保 [directory] 存在。
  Future<Directory> ensure(AppDirectory directory) =>
      Directory(directoryOf(directory)).create(recursive: true);

  /// 创建所有 [AppDirectory.isPersistent] 为 true 的目录。启动时调用。
  Future<void> ensurePersistentDirectories() =>
      Future.wait(AppDirectory.values.where((d) => d.isPersistent).map(ensure));
}
