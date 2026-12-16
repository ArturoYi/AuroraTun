import 'dart:typed_data';

import 'package:aurora_tun_desktop/core/formats/file_format.dart';

/// 可识别的音频格式。
enum AudioFormat implements FileFormat {
  mp3(['mp3'], 'audio/mpeg'),
  flac(['flac'], 'audio/flac'),
  wav(['wav', 'wave'], 'audio/wav'),
  aiff(['aiff', 'aif', 'aifc'], 'audio/aiff'),
  opus(['opus'], 'audio/opus'),
  ogg(['ogg', 'oga'], 'audio/ogg'),
  m4a(['m4a', 'mp4', 'm4b'], 'audio/mp4'),
  aac(['aac'], 'audio/aac');

  const AudioFormat(this.extensions, this.mimeType);

  static const registry = FileFormatRegistry(
    AudioFormat.values,
    headerLength: 36,
  );

  @override
  final List<String> extensions;

  @override
  final String mimeType;

  @override
  bool matchesHeader(Uint8List h) => switch (this) {
    // ID3v2 标签，或无标签时的 MPEG 帧同步（layer 位非 00，以区别于 ADTS）。
    mp3 =>
      HeaderBytes.ascii(h, 'ID3') ||
          (h.length >= 2 &&
              h[0] == 0xFF &&
              (h[1] & 0xE0) == 0xE0 &&
              (h[1] & 0x06) != 0),
    flac => HeaderBytes.ascii(h, 'fLaC'),
    wav => HeaderBytes.ascii(h, 'RIFF') && HeaderBytes.ascii(h, 'WAVE', 8),
    aiff =>
      HeaderBytes.ascii(h, 'FORM') &&
          (HeaderBytes.ascii(h, 'AIFF', 8) || HeaderBytes.ascii(h, 'AIFC', 8)),
    // Ogg 首页固定 27 字节头 + 1 字节段表，编码标识从第 28 字节开始。
    opus =>
      HeaderBytes.ascii(h, 'OggS') && HeaderBytes.ascii(h, 'OpusHead', 28),
    ogg =>
      HeaderBytes.ascii(h, 'OggS') && !HeaderBytes.ascii(h, 'OpusHead', 28),
    m4a => HeaderBytes.ascii(h, 'ftyp', 4),
    aac => h.length >= 2 && h[0] == 0xFF && (h[1] & 0xF6) == 0xF0,
  };

  String get extension => extensions.first;
}
