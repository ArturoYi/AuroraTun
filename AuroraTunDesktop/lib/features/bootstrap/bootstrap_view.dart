import 'package:aurora_tun_desktop/app.dart';
import 'package:aurora_tun_desktop/core/theme/app_theme.dart';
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
      AsyncError(:final error) => _BootstrapShell(
        child: RetryWidget(
          error: error,
          onRetry: ref.read(bootstrapViewModelProvider.notifier).retry,
        ),
      ),
      _ => const _BootstrapShell(child: SplashPage()),
    };
  }
}

/// 启动页和失败页还没有 [MyApp]，需要自己提供文字方向和 Material。
class _BootstrapShell extends StatelessWidget {
  const _BootstrapShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: Scaffold(body: child),
    );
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
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error.toString()),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onRetry, child: const Text('重试')),
            ],
          ),
        ),
      ),
    );
  }
}
