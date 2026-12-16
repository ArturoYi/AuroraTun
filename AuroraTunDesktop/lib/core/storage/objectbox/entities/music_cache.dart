import 'package:objectbox/objectbox.dart';

/// 一首已经读过元数据的缓存音频。
///
/// 身份是 [pathKey]。同一路径只保留一条，再次扫描时不再读取文件。
@Entity()
class MusicCache {
  MusicCache({
    this.id = 0,
    required this.pathKey,
    required this.path,
    required this.title,
    required this.artist,
    this.albumArtist,
    required this.album,
    required this.genre,
    this.year,
    required this.discNumber,
    required this.discTotal,
    required this.trackNumber,
    required this.trackTotal,
    this.comment,
    required this.duration,
    this.bitrate,
    this.sampleRate,
    required this.bitDepth,
    required this.channels,
    this.format,
    this.trackGain,
    this.trackPeak,
    this.albumGain,
    this.albumPeak,
  });

  @Id()
  int id;

  /// 规范化路径的 MD5，32 位小写十六进制。
  ///
  /// 判断这首曲子有没有入库只查这个字段。已有的路径不会再次读取，也不会覆盖。
  @Unique()
  String pathKey;

  /// 缓存文件的绝对路径。
  String path;

  String title;

  /// 曲目艺人。多人用 `/` 连接。
  String artist;

  /// 专辑艺人。合辑用来归专辑。空则展示时回退到 [artist]。
  String? albumArtist;

  String album;

  String genre;

  /// 标签里的年份。没有就是空。
  int? year;

  /// 碟号。没有就是 0。
  int discNumber;

  /// 总碟数。没有就是 0。
  int discTotal;

  /// 曲目号。没有就是 0。
  int trackNumber;

  /// 该碟总曲数。没有就是 0。
  int trackTotal;

  String? comment;

  /// 时长，单位秒。
  double duration;

  /// 音频码率，单位 kbps。没有就是空。
  int? bitrate;

  /// 采样率，单位 Hz。没有就是空。
  int? sampleRate;

  /// 位深。缺省 16；DSD 为 1。
  int bitDepth;

  /// 声道数。读不到就是 0。
  int channels;

  /// 探测到的容器，例如 `Flac`、`Mpeg`、`Aac`。
  String? format;

  /// ReplayGain 曲目增益，单位 dB。没有就是空，不用 0 代替。
  double? trackGain;

  /// ReplayGain 曲目峰值。没有就是空，不用 1.0 代替。
  double? trackPeak;

  /// ReplayGain 专辑增益，单位 dB。没有就是空。
  double? albumGain;

  /// ReplayGain 专辑峰值。没有就是空。
  double? albumPeak;
}
