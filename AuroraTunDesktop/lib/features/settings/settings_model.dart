import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsModelProvider = Provider<SettingsModel>(
  SettingsModel.new,
  name: 'settingsModelProvider',
);

/// 设置页的数据与业务操作。
///
/// 后续在此接入主题、语言等设置项的读写。
class SettingsModel {
  const SettingsModel(this._ref);

  // 后续读取依赖时使用，先保留与 HomeModel 相同的注入方式。
  // ignore: unused_field
  final Ref _ref;
}
