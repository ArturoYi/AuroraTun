import 'package:aurora_tun_desktop/core/audio/cache_metadata.dart';
import 'package:aurora_tun_desktop/core/files/app_directory.dart';
import 'package:aurora_tun_desktop/core/files/app_paths.dart';
import 'package:aurora_tun_desktop/core/files/folder_picker.dart';
import 'package:aurora_tun_desktop/core/files/library_copy.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/music_cache_store.dart';
import 'package:aurora_tun_desktop/features/folder/model/folder_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

final folderViewModelProvider = NotifierProvider<FolderViewModel, FolderState>(
  FolderViewModel.new,
  name: 'folderViewModelProvider',
);

const _progressInterval = Duration(milliseconds: 100);

/// 文件夹页展示状态。
class FolderState {
  const FolderState({
    this.phase,
    this.metadataPhase,
    this.discovered = 0,
    this.total = 0,
    this.copied = 0,
    this.skipped = 0,
    this.failures = 0,
    this.metadataTotal = 0,
    this.metadataSaved = 0,
    this.metadataSkipped = 0,
    this.metadataFailed = 0,
    this.currentName = '',
    this.folderName = '',
    this.message = '',
  });

  final LibraryCopyPhase? phase;
  final MetadataPhase? metadataPhase;
  final int discovered;
  final int total;
  final int copied;
  final int skipped;
  final int failures;
  final int metadataTotal;
  final int metadataSaved;
  final int metadataSkipped;
  final int metadataFailed;
  final String currentName;
  final String folderName;
  final String message;

  bool get showStatus => phase != null || metadataPhase != null;

  bool get isImporting =>
      phase == LibraryCopyPhase.scanning || phase == LibraryCopyPhase.copying;

  bool get isReadingMetadata =>
      metadataPhase == MetadataPhase.preparing ||
      metadataPhase == MetadataPhase.reading;

  bool get isBusy => isImporting || isReadingMetadata;

  bool get isFailed =>
      phase == LibraryCopyPhase.failed || metadataPhase == MetadataPhase.failed;

  bool get progressIndeterminate =>
      metadataPhase == MetadataPhase.preparing ||
      (metadataPhase == null && phase == LibraryCopyPhase.scanning);

  bool get showProgress {
    if (metadataPhase != null) {
      return switch (metadataPhase!) {
        MetadataPhase.preparing || MetadataPhase.reading => true,
        MetadataPhase.done => metadataTotal > 0,
        MetadataPhase.failed => false,
      };
    }
    return switch (phase) {
      LibraryCopyPhase.scanning || LibraryCopyPhase.copying => true,
      LibraryCopyPhase.done => total > 0,
      LibraryCopyPhase.failed || null => false,
    };
  }

  double get progressValue {
    if (metadataPhase != null) {
      if (metadataTotal <= 0) return 0;
      final done = metadataSaved + metadataFailed;
      return (done / metadataTotal).clamp(0, 1).toDouble();
    }
    if (total <= 0) return 0;
    final done = copied + skipped + failures;
    return (done / total).clamp(0, 1).toDouble();
  }

  String get statusTitle {
    if (metadataPhase != null) {
      return switch (metadataPhase!) {
        MetadataPhase.preparing || MetadataPhase.reading => '正在读取元数据',
        MetadataPhase.done => '读取完成',
        MetadataPhase.failed => '读取失败',
      };
    }
    return switch (phase) {
      null => '',
      LibraryCopyPhase.scanning => '正在扫描',
      LibraryCopyPhase.copying => '正在复制',
      LibraryCopyPhase.done => '复制完成',
      LibraryCopyPhase.failed => '复制失败',
    };
  }

  String get statusDetail {
    if (metadataPhase != null) {
      return switch (metadataPhase!) {
        MetadataPhase.preparing => '正在查找音频文件',
        MetadataPhase.reading => _metadataDetail(),
        MetadataPhase.done || MetadataPhase.failed => message,
      };
    }
    return switch (phase) {
      null => '',
      LibraryCopyPhase.scanning => '已发现 $discovered 个文件',
      LibraryCopyPhase.copying => _copyingDetail(),
      LibraryCopyPhase.done || LibraryCopyPhase.failed => message,
    };
  }

  factory FolderState.fromUpdate(
    LibraryCopyUpdate update, {
    required String folderName,
  }) {
    return FolderState(
      phase: update.phase,
      discovered: update.discovered,
      total: update.total,
      copied: update.copied,
      skipped: update.skipped,
      failures: update.failures,
      currentName: update.currentName,
      folderName: folderName,
      message: update.message,
    );
  }

  factory FolderState.fromMetadata(CacheMetadataProgress progress) {
    return FolderState(
      metadataPhase: progress.phase,
      metadataTotal: progress.total,
      metadataSaved: progress.saved,
      metadataSkipped: progress.skipped,
      metadataFailed: progress.failed,
      currentName: progress.currentName,
      folderName: '缓存目录',
      message: progress.message,
    );
  }

  FolderState copyWith({
    LibraryCopyPhase? phase,
    MetadataPhase? metadataPhase,
    int? discovered,
    int? total,
    int? copied,
    int? skipped,
    int? failures,
    int? metadataTotal,
    int? metadataSaved,
    int? metadataSkipped,
    int? metadataFailed,
    String? currentName,
    String? folderName,
    String? message,
  }) {
    return FolderState(
      phase: phase ?? this.phase,
      metadataPhase: metadataPhase ?? this.metadataPhase,
      discovered: discovered ?? this.discovered,
      total: total ?? this.total,
      copied: copied ?? this.copied,
      skipped: skipped ?? this.skipped,
      failures: failures ?? this.failures,
      metadataTotal: metadataTotal ?? this.metadataTotal,
      metadataSaved: metadataSaved ?? this.metadataSaved,
      metadataSkipped: metadataSkipped ?? this.metadataSkipped,
      metadataFailed: metadataFailed ?? this.metadataFailed,
      currentName: currentName ?? this.currentName,
      folderName: folderName ?? this.folderName,
      message: message ?? this.message,
    );
  }

  String _copyingDetail() {
    final parts = <String>['已复制 $copied / $total'];
    if (skipped > 0) parts.add('跳过重复 $skipped');
    if (failures > 0) parts.add('失败 $failures');
    return parts.join(' · ');
  }

  String _metadataDetail() {
    final parts = <String>['已写入 $metadataSaved / $metadataTotal'];
    if (metadataFailed > 0) parts.add('失败 $metadataFailed');
    if (metadataSkipped > 0) parts.add('跳过已保存 $metadataSkipped');
    return parts.join(' · ');
  }
}

/// 文件夹页状态与交互入口。
class FolderViewModel extends Notifier<FolderState> {
  bool _busy = false;

  @override
  FolderState build() {
    ref.read(folderModelProvider);
    return const FolderState();
  }

  /// 选择一个文件夹，扫描其中受支持的文件并复制到缓存目录。
  ///
  /// 用户取消时返回 `null`。否则返回给界面展示的结果说明。
  Future<String?> selectFolder() async {
    final busy = _rejectIfBusy();
    if (busy != null) return busy;
    _busy = true;
    try {
      final path = await ref.read(folderModelProvider).selectFolder();
      if (!ref.mounted || path == null) return null;

      final folderName = p.basename(path);
      final label = folderName.isEmpty ? path : folderName;
      state = FolderState(phase: LibraryCopyPhase.scanning, folderName: label);

      final paths = await ref.read(appPathsLoaderProvider.future);
      if (!ref.mounted) return null;
      final destination = paths.directoryOf(AppDirectory.cachefolder);
      final updates = ref
          .read(folderModelProvider)
          .copySupportedFiles(source: path, destination: destination);

      LibraryCopyUpdate? pending;
      var lastPaint = DateTime.fromMillisecondsSinceEpoch(0);
      await for (final update in updates) {
        if (!ref.mounted) break;
        final due =
            update.isTerminal ||
            DateTime.now().difference(lastPaint) >= _progressInterval;
        if (!due) {
          pending = update;
          continue;
        }
        state = FolderState.fromUpdate(update, folderName: label);
        lastPaint = DateTime.now();
        pending = null;
      }

      if (!ref.mounted) return null;
      if (pending != null) {
        state = FolderState.fromUpdate(pending, folderName: label);
      }
      if (state.phase == LibraryCopyPhase.done ||
          state.phase == LibraryCopyPhase.failed) {
        return state.message.isEmpty ? null : state.message;
      }
      state = state.copyWith(
        phase: LibraryCopyPhase.failed,
        message: '复制中断',
        currentName: '',
      );
      return '复制中断';
    } on FolderPickerException catch (error) {
      return error.message;
    } on ArgumentError catch (error) {
      final message = error.message;
      if (message is String && message.isNotEmpty) return message;
      return '无法保存这个文件夹';
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(
          phase: LibraryCopyPhase.failed,
          message: '复制失败',
          currentName: '',
        );
      }
      return '复制失败';
    } finally {
      _busy = false;
    }
  }

  /// 读取缓存目录里还没有入库的音频元数据，并写入 ObjectBox。
  ///
  /// 返回给界面展示的结果说明。任务被中断且页面已离开时返回 `null`。
  Future<String?> readCacheMetadata() async {
    final busy = _rejectIfBusy();
    if (busy != null) return busy;
    _busy = true;
    try {
      final paths = await ref.read(appPathsLoaderProvider.future);
      if (!ref.mounted) return null;
      final root = paths.directoryOf(AppDirectory.cachefolder);
      final store = ref.read(musicCacheStoreProvider);
      final message = await cacheFolderMetadata(
        root: root,
        store: store,
        onProgress: (progress) {
          if (!ref.mounted) return;
          state = FolderState.fromMetadata(progress);
        },
      );
      if (!ref.mounted) return null;
      return message;
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(
          metadataPhase: MetadataPhase.failed,
          message: '读取元数据失败',
          currentName: '',
        );
      }
      return '读取元数据失败';
    } finally {
      _busy = false;
    }
  }

  String? _rejectIfBusy() {
    if (!_busy) return null;
    if (state.isImporting) return '正在复制，请稍候';
    if (state.isReadingMetadata) return '正在读取元数据，请稍候';
    return '正在处理，请稍候';
  }
}
