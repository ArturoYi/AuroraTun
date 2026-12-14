import 'package:aurora_tun_desktop/app.dart';
import 'package:aurora_tun_desktop/features/bootstrap/bootstrap_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 启动壳：先展示 [SplashPage]，初始化完成后替换为 [MyApp]。
class AppBootstrap extends ConsumerWidget {
  const AppBootstrap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(bootstrapViewModelProvider)) {
      AsyncData() => const MyApp(),
      AsyncError(:final error) => RetryWidget(
        error: error,
        onRetry: ref.read(bootstrapViewModelProvider.notifier).retry,
      ),
      _ => const SplashPage(),
    };
  }
}

/// 启动状态：loading 显示启动页，error 显示重试，data 进入应用。

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Placeholder();
  }
}

/// 失败时显示重试Widget
class RetryWidget extends StatelessWidget {
  const RetryWidget({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Text(error.toString()),
          ElevatedButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
    );
  }
}
