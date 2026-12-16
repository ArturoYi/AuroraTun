import 'package:path/path.dart' as p;

/// 支持的音频文件扩展名。
/// 音频文件扩展名
const Set<String> supportedAudioExtension = {
  '.aac',
  '.ape',
  '.aiff',
  '.aif',
  '.flac',
  '.mp3',
  '.mp4',
  '.m4a',
  '.m4b',
  '.m4p',
  '.m4v',
  '.mpc',
  '.opus',
  '.ogg',
  '.oga',
  '.spx',
  '.wav',
  '.wv',
  '.dff',
  '.dsf',
};

/// 歌词文件扩展名。纯文本 `.txt` 不在其中，避免把说明文件当成歌词。
const Set<String> supportedLyricExtension = {
  '.lrc',
  '.lrcx',
  '.srt',
  '.ass',
  '.ssa',
  '.krc',
  '.qrc',
};

/// 导入时会复制的扩展名，包含音频和歌词。
const Set<String> supportedLibraryExtensions = {
  ...supportedAudioExtension,
  ...supportedLyricExtension,
};

/// 扩展名是否受支持，忽略大小写。
bool isSupportedLibraryFile(String path) {
  return supportedLibraryExtensions.contains(p.extension(path).toLowerCase());
}
