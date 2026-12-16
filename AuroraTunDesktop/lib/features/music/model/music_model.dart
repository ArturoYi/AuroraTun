import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/music_cache_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final musicModelProvider = Provider<MusicModel>(
  (ref) => MusicModel(ref.watch(musicCacheStoreProvider)),
  name: 'musicModelProvider',
);

/// 音乐功能的数据与业务操作。
class MusicModel {
  const MusicModel(this._store);

  final MusicCacheStore _store;

  /// 已入库的曲目。库有写入时会再推一次。
  Stream<List<MusicCache>> watchTracks() => _store.watchTracks();
}
