import 'dart:math' as math;

import 'package:aurora_tun_desktop/core/audio/audio_metadata.dart';
import 'package:aurora_tun_desktop/core/files/audio_files.dart';
import 'package:aurora_tun_desktop/core/files/music_path_key.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/music_cache_store.dart';
import 'package:path/path.dart' as p;

/// 一次交给 Rust 的文件数。
///
/// Rust 内部还会把同时解析的文件限制在少数几个。这里再切开，是为了每批读完就落库，
/// 不把整库的结果一直捧在内存里，界面也能按批刷新进度。
const metadataReadBatchSize = 32;

/// 读取缓存目录元数据时的阶段。
enum MetadataPhase { preparing, reading, done, failed }

/// 一次读取的进度快照。
final class CacheMetadataProgress {
  const CacheMetadataProgress({
    required this.phase,
    this.total = 0,
    this.saved = 0,
    this.skipped = 0,
    this.failed = 0,
    this.currentName = '',
    this.message = '',
  });

  final MetadataPhase phase;

  /// 这次需要读取的新文件数。已经入库的不计入。
  final int total;
  final int saved;
  final int skipped;
  final int failed;
  final String currentName;
  final String message;
}

/// 扫描 [root] 里的音频，把还没有入库的元数据写入 [store]。
///
/// 已有路径键的文件不会打开。返回给界面展示的结果说明。
Future<String> cacheFolderMetadata({
  required String root,
  required MusicCacheStore store,
  required void Function(CacheMetadataProgress progress) onProgress,
}) async {
  onProgress(const CacheMetadataProgress(phase: MetadataPhase.preparing));
  final files = await listAudioFiles(root);
  if (files.isEmpty) {
    const message = '缓存目录里没有音频文件';
    onProgress(
      const CacheMetadataProgress(phase: MetadataPhase.done, message: message),
    );
    return message;
  }

  final existing = store.pathKeys();
  final pending = <String>[];
  final claimed = <String>{};
  var skipped = 0;
  for (final path in files) {
    final key = musicPathKey(path);
    if (existing.contains(key) || !claimed.add(key)) {
      skipped++;
      continue;
    }
    pending.add(path);
  }

  if (pending.isEmpty) {
    final message = '没有新的音频，已跳过 $skipped 个';
    onProgress(
      CacheMetadataProgress(
        phase: MetadataPhase.done,
        skipped: skipped,
        message: message,
      ),
    );
    return message;
  }

  var saved = 0;
  var failed = 0;
  for (var start = 0; start < pending.length; start += metadataReadBatchSize) {
    final end = math.min(start + metadataReadBatchSize, pending.length);
    final batch = pending.sublist(start, end);
    onProgress(
      CacheMetadataProgress(
        phase: MetadataPhase.reading,
        total: pending.length,
        saved: saved,
        skipped: skipped,
        failed: failed,
        currentName: p.basename(batch.first),
      ),
    );
    final results = await readLibraryCache(paths: batch);
    final entries = <MusicCache>[];
    for (final result in results) {
      final metadata = result.metadata;
      if (metadata == null) {
        failed++;
        continue;
      }
      entries.add(_musicCacheFrom(metadata));
    }
    store.putNew(entries);
    saved += entries.length;
  }

  final message = _message(saved: saved, skipped: skipped, failed: failed);
  onProgress(
    CacheMetadataProgress(
      phase: MetadataPhase.done,
      total: pending.length,
      saved: saved,
      skipped: skipped,
      failed: failed,
      message: message,
    ),
  );
  return message;
}

MusicCache _musicCacheFrom(LibraryCacheMetadata metadata) {
  return MusicCache(
    pathKey: musicPathKey(metadata.path),
    path: metadata.path,
    title: metadata.title,
    artist: metadata.artist,
    albumArtist: metadata.albumArtist,
    album: metadata.album,
    genre: metadata.genre,
    year: metadata.year,
    discNumber: metadata.discNumber,
    discTotal: metadata.discTotal,
    trackNumber: metadata.trackNumber,
    trackTotal: metadata.trackTotal,
    comment: metadata.comment,
    duration: metadata.duration,
    bitrate: metadata.bitrate,
    sampleRate: metadata.sampleRate,
    bitDepth: metadata.bitDepth,
    channels: metadata.channels,
    format: metadata.format,
    trackGain: metadata.trackGain,
    trackPeak: metadata.trackPeak,
    albumGain: metadata.albumGain,
    albumPeak: metadata.albumPeak,
  );
}

String _message({
  required int saved,
  required int skipped,
  required int failed,
}) {
  final parts = <String>['已写入 $saved 个'];
  if (skipped > 0) parts.add('跳过 $skipped 个');
  if (failed > 0) parts.add('失败 $failed 个');
  return parts.join('，');
}
