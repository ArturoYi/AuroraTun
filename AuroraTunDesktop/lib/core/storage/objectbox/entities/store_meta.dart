import 'package:objectbox/objectbox.dart';

/// ObjectBox 存储的内部元数据。
///
/// 业务实体请放在 `lib/core/storage/objectbox/entities/`，
/// 使用 `@Entity()` 标注。新增或修改实体后运行：
/// `dart run build_runner build --delete-conflicting-outputs`
///
/// 该实体仅用于登记 schema，不承载 SharedPreferences 中的键值偏好。
@Entity()
class StoreMeta {
  StoreMeta({
    this.id = 0,
    this.schemaVersion = currentSchemaVersion,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  static const currentSchemaVersion = 1;

  @Id()
  int id;

  int schemaVersion;

  @Property(type: PropertyType.date)
  DateTime updatedAt;
}
