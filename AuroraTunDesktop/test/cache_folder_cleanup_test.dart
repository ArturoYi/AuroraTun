import 'dart:io';

import 'package:aurora_tun_desktop/core/files/cache_folder_cleanup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('删除不支持的后缀，保留音频、歌词和复制索引', () async {
    final root = await Directory.systemTemp.createTemp('cache-cleanup-');
    try {
      await _touch(root, 'notes/readme.txt');
      await _touch(root, 'album/song.mp3');
      await _touch(root, 'album/song.LRC');
      await _touch(root, 'album/note.TXT');
      await _touch(root, '.library-index.ndjson', 'keep');
      await _touch(root, '.library-index.ndjson.tmp', 'keep');
      await _touch(root, '.copy-tmp/partial.mp3');
      await _touch(root, '.git/config.txt');

      await deleteUnsupportedCacheFiles(root.path);

      expect(await _exists(root, 'album/song.mp3'), isTrue);
      expect(await _exists(root, 'album/song.LRC'), isTrue);
      expect(
        await File(p.join(root.path, '.library-index.ndjson')).readAsString(),
        'keep',
      );
      expect(
        await File(p.join(root.path, '.library-index.ndjson.tmp'))
            .readAsString(),
        'keep',
      );

      expect(await _exists(root, 'notes/readme.txt'), isFalse);
      expect(await _exists(root, 'notes'), isFalse);
      expect(await _exists(root, 'album/note.TXT'), isFalse);
      expect(await _exists(root, 'album'), isTrue);
      expect(await _exists(root, '.copy-tmp/partial.mp3'), isFalse);
      expect(await _exists(root, '.copy-tmp'), isFalse);
      expect(await _exists(root, '.git/config.txt'), isFalse);
      expect(await _exists(root, '.git'), isFalse);
    } finally {
      if (await root.exists()) await root.delete(recursive: true);
    }
  });

  test('目录不存在时直接返回', () async {
    final missing = p.join(
      Directory.systemTemp.path,
      'cache-cleanup-missing-${DateTime.now().microsecondsSinceEpoch}',
    );
    await deleteUnsupportedCacheFiles(missing);
    expect(await Directory(missing).exists(), isFalse);
  });
}

Future<void> _touch(
  Directory root,
  String relative, [
  String contents = 'x',
]) async {
  final file = File(p.join(root.path, relative));
  await file.parent.create(recursive: true);
  await file.writeAsString(contents);
}

Future<bool> _exists(Directory root, String relative) async {
  final type = await FileSystemEntity.type(p.join(root.path, relative));
  return type != FileSystemEntityType.notFound;
}
