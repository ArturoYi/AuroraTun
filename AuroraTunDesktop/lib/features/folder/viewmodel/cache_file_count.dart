import 'package:aurora_tun_desktop/core/files/app_directory.dart';
import 'package:aurora_tun_desktop/core/files/app_paths.dart';
import 'package:aurora_tun_desktop/core/files/visible_file_count.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 缓存目录中当前可见文件的数量，随目录内容变化更新。
///
/// 页面离开后停止监听。再次进入时会先统计一次，再继续监听。
final cacheFolderFileCountProvider = StreamProvider.autoDispose<int>(
  (ref) async* {
    final paths = await ref.watch(appPathsLoaderProvider.future);
    yield* watchVisibleFileCount(paths.directoryOf(AppDirectory.cachefolder));
  },
  retry: (_, _) => null,
  name: 'cacheFolderFileCountProvider',
);
