import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/objectbox.g.dart';
import 'package:aurora_tun_desktop/core/storage/objectbox/objectbox_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 曲库缓存的同步访问入口。
///
/// 仅在启动流程完成后可读。测试中可 override [objectBoxStoreProvider]。
final musicCacheStoreProvider = Provider<MusicCacheStore>(
  (ref) => MusicCacheStore(ref.watch(objectBoxStoreProvider)),
  name: 'musicCacheStoreProvider',
);

/// 按路径键读写 [MusicCache]。
///
/// 已保存的键不会再次写入。调用方应先用 [pathKeys] 去掉这些路径，避免重复读文件。
final class MusicCacheStore {
  MusicCacheStore(this._store);

  final Store _store;

  Box<MusicCache> get _box => _store.box<MusicCache>();

  /// 已经入库的路径键。只读这一列，不把整条曲目载入内存。
  Set<String> pathKeys() {
    final query = _box.query().build();
    try {
      return query.property(MusicCache_.pathKey).find().toSet();
    } finally {
      query.close();
    }
  }

  /// 写入还没有入库的曲目。
  ///
  /// [items] 里的 [MusicCache.pathKey] 必须互不相同，且不能与库中已有的键冲突。
  void putNew(List<MusicCache> items) {
    if (items.isEmpty) return;
    _store.runInTransaction(TxMode.write, () {
      _box.putMany(items);
    });
  }

  /// 按艺人、专辑、碟号、曲目号听曲库变化。
  ///
  /// 订阅开始时先给出当前列表。取消订阅后会关掉查询。
  Stream<List<MusicCache>> watchTracks() async* {
    final queries = _ordered().watch(triggerImmediately: true);
    Query<MusicCache>? query;
    try {
      await for (final next in queries) {
        query ??= next;
        yield List<MusicCache>.unmodifiable(next.find());
      }
    } finally {
      query?.close();
    }
  }

  QueryBuilder<MusicCache> _ordered() {
    return _box.query()
      ..order(MusicCache_.artist)
      ..order(MusicCache_.album)
      ..order(MusicCache_.discNumber)
      ..order(MusicCache_.trackNumber)
      ..order(MusicCache_.title);
  }
}
