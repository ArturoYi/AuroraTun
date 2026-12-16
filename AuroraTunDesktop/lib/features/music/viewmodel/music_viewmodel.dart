import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/features/music/model/music_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final musicViewModelProvider = NotifierProvider<MusicViewModel, MusicState>(
  MusicViewModel.new,
  name: 'musicViewModelProvider',
);

/// 音乐页展示状态。
class MusicState {
  const MusicState({this.tracks, this.message = ''});

  /// 还没读到曲库时为空。空列表表示库里没有曲目。
  final List<MusicCache>? tracks;
  final String message;
}

/// 音乐页状态与交互入口。
class MusicViewModel extends Notifier<MusicState> {
  @override
  MusicState build() {
    final subscription = ref
        .watch(musicModelProvider)
        .watchTracks()
        .listen(
          (tracks) {
            if (!ref.mounted) return;
            state = MusicState(tracks: tracks);
          },
          onError: (Object _, StackTrace _) {
            if (!ref.mounted) return;
            state = const MusicState(tracks: [], message: '曲目读取失败');
          },
        );
    ref.onDispose(subscription.cancel);
    return const MusicState();
  }
}
