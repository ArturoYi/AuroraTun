import 'package:aurora_tun_desktop/core/storage/preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Locale;

/// 应用支持的语言与解析规则。
///
/// 目前仅英语和中文；无法匹配时回退到 [fallback]。
abstract final class AppLocales {
  static const english = Locale('en');
  static const chinese = Locale('zh');

  /// 不支持的语言回退到中文。
  static const fallback = chinese;

  /// 传给 [MaterialApp.supportedLocales] 的列表。中文放在首位，作为默认回退语言。
  static const supported = <Locale>[chinese, english];

  static bool isSupported(
    Locale locale, [
    Iterable<Locale> locales = supported,
  ]) {
    final language = locale.languageCode.toLowerCase();
    for (final candidate in locales) {
      if (candidate.languageCode.toLowerCase() == language) return true;
    }
    return false;
  }

  /// 将单个语言解析为受支持的语言；不支持时返回 [fallback]。
  ///
  /// 匹配成功时保留原始 locale，以便继续使用地区和文字变体。
  static Locale resolve(Locale locale, [Iterable<Locale> locales = supported]) {
    return isSupported(locale, locales) ? locale : fallback;
  }

  /// 按系统偏好列表解析语言：优先使用第一个受支持的语言，全部不支持时回退到中文。
  static Locale resolveList(
    List<Locale>? preferredLocales,
    Iterable<Locale> supportedLocales,
  ) {
    if (preferredLocales != null) {
      for (final locale in preferredLocales) {
        if (isSupported(locale, supportedLocales)) return locale;
      }
    }
    return fallback;
  }
}

/// 当前应用语言；`null` 表示跟随系统。
final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(
  LocaleNotifier.new,
  name: 'localeProvider',
);

class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    final tag = ref
        .read(sharedPreferencesProvider)
        .getString(PreferenceKeys.locale);
    if (tag == null) return null;
    final parsed = _parseLanguageTag(tag);
    return parsed == null ? null : AppLocales.resolve(parsed);
  }

  /// 传入 `null` 恢复跟随系统。不支持的语言会回退到中文。先更新内存状态，写入失败时回滚。
  Future<void> setLocale(Locale? locale) async {
    final resolved = locale == null ? null : AppLocales.resolve(locale);
    final previous = state;
    if (previous == resolved) return;
    state = resolved;
    final prefs = ref.read(sharedPreferencesProvider);
    try {
      if (resolved == null) {
        await prefs.remove(PreferenceKeys.locale);
      } else {
        await prefs.setString(PreferenceKeys.locale, resolved.toLanguageTag());
      }
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }

  /// 解析 BCP-47 标签，如 `zh`、`zh-CN`、`zh-Hans-CN`。
  static Locale? _parseLanguageTag(String tag) {
    final parts = tag.split('-');
    if (parts.first.isEmpty || parts.first == 'und') return null;
    String? script;
    String? country;
    for (final part in parts.skip(1)) {
      if (part.length == 4) {
        script = part;
      } else if (part.length == 2 || part.length == 3) {
        country = part;
      }
    }
    return Locale.fromSubtags(
      languageCode: parts.first,
      scriptCode: script,
      countryCode: country,
    );
  }
}
