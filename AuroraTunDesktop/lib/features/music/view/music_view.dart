import 'package:aurora_tun_desktop/core/storage/objectbox/entities/entities.dart';
import 'package:aurora_tun_desktop/core/theme/app_colors.dart';
import 'package:aurora_tun_desktop/features/music/viewmodel/music_viewmodel.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// 音乐页视图。展示已入库的曲目，交互交给 ViewModel。
@RoutePage(name: 'MusicViewRoute')
class MusicView extends ConsumerWidget {
  const MusicView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(musicViewModelProvider);
    final colors = Theme.of(context).colorScheme;
    final tracks = state.tracks;
    final countStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final labelStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: colors.onSurfaceVariant);
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24 + WindowTopBarArea.height, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('音乐', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: tracks?.length.toString() ?? '–',
                  style: countStyle,
                ),
                const TextSpan(text: ' '),
                TextSpan(text: '首曲目', style: labelStyle),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: _LibraryBody(state: state)),
        ],
      ),
    );
  }
}

class _LibraryBody extends StatelessWidget {
  const _LibraryBody({required this.state});

  final MusicState state;

  @override
  Widget build(BuildContext context) {
    final tracks = state.tracks;
    if (tracks == null) return const SizedBox.shrink();
    if (state.message.isNotEmpty) return _LibraryNote(text: state.message);
    if (tracks.isEmpty) {
      return const _LibraryNote(text: '还没有曲目。在文件夹页读取元数据后会显示在这里。');
    }
    return Column(
      children: [
        const _TrackHeader(),
        Divider(color: Theme.of(context).colorScheme.outlineVariant),
        Expanded(
          child: ListView.builder(
            itemCount: tracks.length,
            itemBuilder: (context, index) => _TrackRow(track: tracks[index]),
          ),
        ),
      ],
    );
  }
}

class _LibraryNote extends StatelessWidget {
  const _LibraryNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// 曲目号、封面、标题区、专辑、时长共用同一套列宽。
class _TrackSlot extends StatelessWidget {
  const _TrackSlot({
    required this.number,
    required this.cover,
    required this.primary,
    required this.album,
    required this.duration,
  });

  final Widget number;
  final Widget cover;
  final Widget primary;
  final Widget album;
  final Widget duration;

  static const numberWidth = 40.0;
  static const coverSize = 40.0;
  static const durationWidth = 64.0;
  static const gap = 16.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          SizedBox(width: numberWidth, child: number),
          const SizedBox(width: gap),
          cover,
          const SizedBox(width: gap),
          Expanded(flex: 4, child: primary),
          const SizedBox(width: gap),
          Expanded(flex: 3, child: album),
          const SizedBox(width: gap),
          SizedBox(width: durationWidth, child: duration),
        ],
      ),
    );
  }
}

class _TrackHeader extends StatelessWidget {
  const _TrackHeader();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppColors.of(context).faint);
    return SizedBox(
      height: 32,
      child: _TrackSlot(
        number: const SizedBox.shrink(),
        cover: const SizedBox(width: _TrackSlot.coverSize),
        primary: Text('标题', maxLines: 1, style: style),
        album: Text('专辑', maxLines: 1, style: style),
        duration: Text(
          '时长',
          maxLines: 1,
          textAlign: TextAlign.end,
          style: style,
        ),
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({required this.track});

  final MusicCache track;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return SizedBox(
      height: 64,
      child: _TrackSlot(
        number: Text(
          _trackNumber(track.trackNumber),
          maxLines: 1,
          textAlign: TextAlign.end,
          style: secondary?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        cover: const _CoverPlaceholder(),
        primary: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _title(track),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _text(track.artist),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: secondary,
            ),
          ],
        ),
        album: Text(
          _text(track.album),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        duration: Text(
          _duration(track.duration),
          maxLines: 1,
          textAlign: TextAlign.end,
          style: secondary?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// 封面位置先留空。内嵌图片以后再填，不走网络。
class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const SizedBox.square(dimension: _TrackSlot.coverSize),
    );
  }
}

String _title(MusicCache track) {
  final title = track.title.trim();
  if (title.isNotEmpty) return title;
  final name = p.basenameWithoutExtension(track.path).trim();
  return name.isEmpty ? '–' : name;
}

String _trackNumber(int number) => number <= 0 ? '–' : number.toString();

String _text(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? '–' : trimmed;
}

String _duration(double seconds) {
  if (seconds <= 0) return '–';
  final total = seconds.round();
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final remain = total % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = remain.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$minutes:$ss';
}
