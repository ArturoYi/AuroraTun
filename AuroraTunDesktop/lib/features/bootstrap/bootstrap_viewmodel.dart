import 'package:aurora_tun_desktop/features/bootstrap/bootstrap_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final bootstrapViewModelProvider =
    AsyncNotifierProvider<BootstrapViewModel, void>(
      BootstrapViewModel.new,
      retry: (_, _) => null,
      name: 'bootstrapViewModelProvider',
    );

/// 启动状态：loading 显示启动页，error 显示重试，data 进入应用。
class BootstrapViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() => ref.read(bootstrapModelProvider).initialize();

  void retry() {
    ref.read(bootstrapModelProvider).reset();
    ref.invalidateSelf();
  }
}
