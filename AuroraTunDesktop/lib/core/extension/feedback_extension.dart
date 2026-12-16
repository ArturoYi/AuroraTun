import 'package:aurora_tun_desktop/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

extension FeedbackX on BuildContext {
  /// 底部居中的短提示，外观对齐设计稿里导入文件夹时的 toast。
  void showMessage(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(AppMessageSnackBar(message: message));
  }

  Future<bool> confirm({
    required String title,
    String? content,
    String confirmText = '确定',
    String cancelText = '取消',
  }) async {
    final result = await showDialog<bool>(
      context: this,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: content == null ? null : Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelText),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

/// 设计稿 toast：居中浮层、勾选图标、一行说明。约 2.2 秒后消失。
///
/// 亮色也用深色浮层，和稿面一致；勾选色固定为稿里的成功绿。
class AppMessageSnackBar extends SnackBar {
  AppMessageSnackBar({super.key, required String message})
    : super(
        content: _AppMessageBody(message: message),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.only(bottom: 24),
        shape: const RoundedRectangleBorder(),
        clipBehavior: Clip.none,
        duration: const Duration(milliseconds: 2200),
      );
}

class _AppMessageBody extends StatelessWidget {
  const _AppMessageBody({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final background = dark
        ? scheme.surfaceContainerHighest
        : scheme.inverseSurface;
    final foreground = dark ? scheme.onSurface : scheme.onInverseSurface;
    final border = dark ? scheme.outline : foreground.withValues(alpha: 0.13);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = screenWidth > 64 ? screenWidth - 48 : screenWidth;

    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x73000000),
                blurRadius: 50,
                offset: Offset(0, 18),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ToastCheck(color: AppColors.dark.success),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: foreground, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 稿面 toast 的线性勾，viewBox 24、描边 1.8。
class _ToastCheck extends StatelessWidget {
  const _ToastCheck({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(18),
      painter: _ToastCheckPainter(color),
    );
  }
}

class _ToastCheckPainter extends CustomPainter {
  const _ToastCheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..save()
      ..scale(size.width / 24)
      ..drawPath(
        Path()
          ..moveTo(20, 6)
          ..relativeLineTo(-11, 11)
          ..relativeLineTo(-5, -5),
        paint,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ToastCheckPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
