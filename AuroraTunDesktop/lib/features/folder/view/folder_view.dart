import 'package:aurora_tun_desktop/core/extension/feedback_extension.dart';
import 'package:aurora_tun_desktop/core/theme/app_colors.dart';
import 'package:aurora_tun_desktop/features/folder/viewmodel/cache_file_count.dart';
import 'package:aurora_tun_desktop/features/folder/viewmodel/folder_viewmodel.dart';
import 'package:aurora_tun_desktop/features/shell/top_bar_area.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 文件夹页视图。展示导入、读取元数据的进度和缓存文件数量，交互交给 ViewModel。
@RoutePage(name: 'FolderViewRoute')
class FolderView extends ConsumerWidget {
  const FolderView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(folderViewModelProvider);
    final cacheCount = ref.watch(cacheFolderFileCountProvider).asData?.value;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24 + WindowTopBarArea.height, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('文件夹', style: Theme.of(context).textTheme.headlineSmall),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ReadMetadataButton(
                    onPressed: state.isBusy
                        ? null
                        : () async {
                            final message = await ref
                                .read(folderViewModelProvider.notifier)
                                .readCacheMetadata();
                            if (message == null || !context.mounted) return;
                            context.showMessage(message);
                          },
                  ),
                  const SizedBox(width: 8),
                  _SelectFolderButton(
                    onPressed: state.isBusy
                        ? null
                        : () async {
                            final message = await ref
                                .read(folderViewModelProvider.notifier)
                                .selectFolder();
                            if (message == null || !context.mounted) return;
                            context.showMessage(message);
                          },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '导入本地音乐文件夹并扫描和整理你的曲库',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          _CacheFileCount(count: cacheCount),
          if (state.showStatus) ...[
            const SizedBox(height: 24),
            _ImportStatus(state: state),
          ],
        ],
      ),
    );
  }
}

/// 缓存目录里当前的文件数量。统计完成前显示占位符。
class _CacheFileCount extends StatelessWidget {
  const _CacheFileCount({required this.count});

  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numberStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final labelStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: count?.toString() ?? '–', style: numberStyle),
          const TextSpan(text: ' '),
          TextSpan(text: '个缓存文件', style: labelStyle),
        ],
      ),
    );
  }
}

/// 扫描和复制的进度。漫长任务时留在页面上，而不是只靠结束后的提示。
class _ImportStatus extends StatelessWidget {
  const _ImportStatus({required this.state});

  final FolderState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detailColor = state.isFailed ? scheme.error : scheme.onSurfaceVariant;
    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(state.statusTitle, style: theme.textTheme.titleSmall),
              if (state.folderName.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  state.folderName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.of(context).faint,
                  ),
                ),
              ],
              if (state.showProgress) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: state.progressIndeterminate
                      ? null
                      : state.progressValue,
                ),
              ],
              if (state.statusDetail.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  state.statusDetail,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: detailColor,
                  ),
                ),
              ],
              if (state.currentName.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  state.currentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.of(context).faint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 描边的元数据按钮。和主按钮同一色相，用描边而不是第二块渐变。
class _ReadMetadataButton extends StatelessWidget {
  const _ReadMetadataButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = Theme.of(context).colorScheme.primary;
    final overlay = foreground.withValues(alpha: 0.12);
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: foreground.withValues(alpha: 0.45)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(8),
            hoverColor: overlay,
            highlightColor: overlay,
            splashColor: overlay,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.audio_file_outlined,
                      size: 20,
                      color: foreground,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '读取元数据',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 同色相渐变的目录选择按钮。
class _SelectFolderButton extends StatelessWidget {
  const _SelectFolderButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = Theme.of(context).colorScheme.onPrimary;
    final overlay = foreground.withValues(alpha: 0.12);
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.of(context).gradient,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(8),
            hoverColor: overlay,
            highlightColor: overlay,
            splashColor: overlay,
            child: SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.folder_outlined, size: 20, color: foreground),
                    const SizedBox(width: 8),
                    Text(
                      '选择文件夹',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
