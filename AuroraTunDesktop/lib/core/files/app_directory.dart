/// path_provider 提供的平台根目录。
///
/// | 根目录    | macOS（沙箱）                                                         | Windows                         |
/// | --------- | --------------------------------------------------------------------- | ------------------------------- |
/// | [support] | `~/Library/Containers/<id>/Data/Library/Application Support/<id>`     | `%APPDATA%\<company>\<product>` |
enum AppRoot {
  /// 持久数据，不会被系统清理。
  support,
}

/// 应用自行管理的目录。
///
/// [segments] 只决定磁盘位置。
enum AppDirectory {
  /// ObjectBox 数据库文件，由 ObjectBox 自行管理。
  objectbox(AppRoot.support, ['objectbox']),
  cachefolder(AppRoot.support, ['cachefolder']);

  const AppDirectory(this.root, this.segments);

  final AppRoot root;
  final List<String> segments;

  /// 是否位于 [AppRoot.support]，不会被系统清理。
  bool get isPersistent => root == AppRoot.support;
}
