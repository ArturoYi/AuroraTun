import 'package:aurora_tun_desktop/features/home/home_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final homeViewModelProvider = NotifierProvider<HomeViewModel, HomeState>(
  HomeViewModel.new,
  name: 'homeViewModelProvider',
);

/// 首页展示状态。后续按界面需要补充字段。
class HomeState {
  const HomeState();
}

/// 首页状态与交互入口。
class HomeViewModel extends Notifier<HomeState> {
  @override
  HomeState build() {
    ref.read(homeModelProvider);
    return const HomeState();
  }
}
