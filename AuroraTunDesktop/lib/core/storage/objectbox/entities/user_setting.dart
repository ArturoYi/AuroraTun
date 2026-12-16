import 'package:objectbox/objectbox.dart';

/// 用户设置，全库只保留一条，主键固定为 [singletonId]。
///
/// [folders] 保存用户选择过的目录绝对路径，按选择顺序追加。
@Entity()
class UserSetting {
  UserSetting({this.id = singletonId, this.folders = const []});

  /// 固定主键。读写都使用这个 id，避免出现多条设置。
  static const singletonId = 1;

  @Id(assignable: true)
  int id;

  /// 用户选择过的目录，绝对路径，新目录追加在末尾。
  List<String> folders;
}
