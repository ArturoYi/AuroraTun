import 'package:flutter_riverpod/flutter_riverpod.dart';

final homeModelProvider = Provider<HomeModel>(
  HomeModel.new,
  name: 'homeModelProvider',
);

/// 首页的数据与业务操作。
///
/// 后续在此接入隧道状态、连接控制等数据源。
class HomeModel {
  const HomeModel(this._ref);

  // 后续读取依赖时使用，先保留与 BootstrapModel 相同的注入方式。
  // ignore: unused_field
  final Ref _ref;
}
