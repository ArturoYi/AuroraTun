use std::panic::{catch_unwind, AssertUnwindSafe};

use lofty::config::ParseOptions;
use lofty::file::{AudioFile, FileType, TaggedFile, TaggedFileExt};
use lofty::picture::PictureType;
use lofty::prelude::*;
use lofty::probe::Probe;
use lofty::tag::{ItemKey, ItemValue, Tag, TagItem, TagType};

/// 一个音频文件的元数据。
///
/// 规范化字段按该格式的主标签优先，缺的键再从其他标签补齐。
/// ID3v1 最后才参与补齐，避免截断值盖掉更完整的标签。
/// [AudioMetadata.tags] 保留文件里每一套标签的全部文本项。
/// 封面字节不在这里返回，只标明 [AudioMetadata.has_picture]。
#[derive(Debug)]
pub struct AudioMetadata {
    pub path: String,
    /// lofty 识别出的容器，例如 `mp3`、`flac`、`mp4`。
    pub format: String,
    /// 时长，单位毫秒。
    pub duration_ms: Option<u32>,
    /// 音频码率，单位 kbps。
    pub bitrate_kbps: Option<u32>,
    /// 采样率，单位 Hz。
    pub sample_rate: Option<u32>,
    pub channels: Option<u8>,
    pub bit_depth: Option<u8>,
    pub title: Option<String>,
    pub artist: Option<String>,
    pub album: Option<String>,
    pub album_artist: Option<String>,
    pub track_number: Option<u32>,
    pub track_total: Option<u32>,
    pub disc_number: Option<u32>,
    pub disc_total: Option<u32>,
    /// 录音日期，能解析到日时形如 `2024-05-01`。
    pub recording_date: Option<String>,
    pub year: Option<u32>,
    pub genre: Option<String>,
    pub composer: Option<String>,
    pub comment: Option<String>,
    /// 内嵌歌词。外置歌词文件不在这里解析。
    pub lyrics: Option<String>,
    pub has_picture: bool,
    pub tags: Vec<AudioTagItem>,
}

/// 某一套标签里的一个文本项。
///
/// 二进制内容不会展开，只记字节数。封面用 [read_pictures]。
#[derive(Debug)]
pub struct AudioTagItem {
    /// 标签格式，例如 `id3v2`、`vorbis`、`mp4`。
    pub tag_type: String,
    /// 该格式里的原始键，例如 ID3 的 `TIT2`、Vorbis 的 `TITLE`。
    pub key: String,
    pub value: String,
}

/// 内嵌图片。批量扫描时不要调用，封面字节会跨语言边界复制。
#[derive(Debug)]
pub struct AudioPicture {
    pub mime_type: String,
    /// 图片用途，封面为 `cover_front`。
    pub kind: String,
    pub description: Option<String>,
    pub data: Vec<u8>,
}

/// 批量读取的单条结果。失败的文件不会让整批中断。
#[derive(Debug)]
pub struct MetadataResult {
    pub path: String,
    pub metadata: Option<AudioMetadata>,
    pub error: Option<String>,
}

/// 读取一个音频文件的元数据。
///
/// [path] 是本地文件路径。文件不存在、格式无法识别或标签损坏时返回错误。
pub async fn read_metadata(path: String) -> Result<AudioMetadata, String> {
    blocking(move || read_metadata_sync(&path)).await?
}

/// 批量读取元数据，并保持与 [paths] 相同的顺序。
///
/// 单个文件失败时记在对应的 [MetadataResult.error] 里。
/// 只有读取任务本身中断时，这个函数才返回错误。
pub async fn read_metadata_batch(paths: Vec<String>) -> Result<Vec<MetadataResult>, String> {
    if paths.is_empty() {
        return Ok(Vec::new());
    }
    blocking(move || read_metadata_batch_sync(paths)).await
}

/// 读取一个音频文件里的全部内嵌图片。
///
/// 结果把 `cover_front` 排在前面。没有图片时返回空列表。
pub async fn read_pictures(path: String) -> Result<Vec<AudioPicture>, String> {
    blocking(move || read_pictures_sync(&path)).await?
}

async fn blocking<T: Send + 'static>(
    task: impl FnOnce() -> T + Send + 'static,
) -> Result<T, String> {
    flutter_rust_bridge::spawn_blocking_with(task, ())
        .await
        .map_err(|err| format!("读取任务中断：{err}"))
}

fn read_metadata_sync(path: &str) -> Result<AudioMetadata, String> {
    let tagged = open_tagged(path)?;
    Ok(metadata_from(path, &tagged))
}

fn read_pictures_sync(path: &str) -> Result<Vec<AudioPicture>, String> {
    let tagged = open_tagged(path)?;
    Ok(collect_pictures(&ordered_tags(&tagged)))
}

fn read_metadata_batch_sync(paths: Vec<String>) -> Vec<MetadataResult> {
    if paths.len() <= 1 {
        return paths.into_iter().map(read_one_result).collect();
    }

    let workers = std::thread::available_parallelism()
        .map(|count| count.get())
        .unwrap_or(1)
        .clamp(1, 8)
        .min(paths.len());
    let chunk_size = paths.len().div_ceil(workers);

    std::thread::scope(|scope| {
        let mut handles = Vec::with_capacity(workers);
        for chunk in paths.chunks(chunk_size) {
            let owned = chunk.to_vec();
            handles.push(
                scope.spawn(move || owned.into_iter().map(read_one_result).collect::<Vec<_>>()),
            );
        }
        handles
            .into_iter()
            .flat_map(|handle| handle.join().unwrap_or_default())
            .collect()
    })
}

fn read_one_result(path: String) -> MetadataResult {
    let outcome = catch_unwind(AssertUnwindSafe(|| read_metadata_sync(&path)));
    match outcome {
        Ok(Ok(metadata)) => MetadataResult {
            path,
            metadata: Some(metadata),
            error: None,
        },
        Ok(Err(message)) => MetadataResult {
            path,
            metadata: None,
            error: Some(message),
        },
        Err(_) => MetadataResult {
            path,
            metadata: None,
            error: Some("读取时发生内部错误".to_string()),
        },
    }
}

fn open_tagged(path: &str) -> Result<TaggedFile, String> {
    open_tagged_with(path, ParseOptions::new())
}

pub(crate) fn open_tagged_with(path: &str, options: ParseOptions) -> Result<TaggedFile, String> {
    if path.trim().is_empty() {
        return Err("路径为空".to_string());
    }

    let probe = Probe::open(path)
        .map_err(|err| format!("无法打开文件：{err}"))?
        .options(options)
        .guess_file_type()
        .map_err(|err| format!("无法识别音频格式：{err}"))?;
    probe
        .read()
        .map_err(|err| format!("无法读取音频元数据：{err}"))
}

fn metadata_from(path: &str, tagged: &TaggedFile) -> AudioMetadata {
    let properties = tagged.properties();
    let ordered = ordered_tags(tagged);
    let recording = ordered.iter().find_map(|tag| tag.date());

    AudioMetadata {
        path: path.to_string(),
        format: format_name(tagged.file_type()),
        duration_ms: duration_ms(properties.duration()),
        bitrate_kbps: positive_u32(properties.audio_bitrate())
            .or_else(|| positive_u32(properties.overall_bitrate())),
        sample_rate: positive_u32(properties.sample_rate()),
        channels: positive_u8(properties.channels()),
        bit_depth: positive_u8(properties.bit_depth()),
        title: first_text(&ordered, |tag| tag.title()),
        artist: first_text(&ordered, |tag| tag.artist()),
        album: first_text(&ordered, |tag| tag.album()),
        album_artist: first_key(&ordered, ItemKey::AlbumArtist)
            .or_else(|| first_key(&ordered, ItemKey::AlbumArtists)),
        track_number: first_number(&ordered, |tag| tag.track()),
        track_total: first_number(&ordered, |tag| tag.track_total()),
        disc_number: first_number(&ordered, |tag| tag.disk()),
        disc_total: first_number(&ordered, |tag| tag.disk_total()),
        recording_date: recording.as_ref().map(ToString::to_string),
        year: recording
            .as_ref()
            .map(|value| u32::from(value.year))
            .filter(|year| *year > 0),
        genre: first_text(&ordered, |tag| tag.genre()),
        composer: first_key(&ordered, ItemKey::Composer),
        comment: first_text(&ordered, |tag| tag.comment()),
        lyrics: first_key(&ordered, ItemKey::Lyrics)
            .or_else(|| first_key(&ordered, ItemKey::UnsyncLyrics)),
        has_picture: ordered.iter().any(|tag| tag.picture_count() > 0),
        tags: raw_items(tagged),
    }
}

pub(crate) fn ordered_tags(tagged: &TaggedFile) -> Vec<&Tag> {
    let primary = match tagged.file_type() {
        FileType::Custom(_) => None,
        other => Some(other.primary_tag_type()),
    };
    let mut tags: Vec<&Tag> = tagged.tags().iter().collect();
    tags.sort_by_key(|tag| match primary {
        Some(primary) => tag_rank(tag.tag_type(), primary),
        None => u8::from(tag.tag_type() == TagType::Id3v1),
    });
    tags
}

fn tag_rank(tag_type: TagType, primary: TagType) -> u8 {
    if tag_type == primary {
        0
    } else if tag_type == TagType::Id3v1 {
        2
    } else {
        1
    }
}

fn raw_items(tagged: &TaggedFile) -> Vec<AudioTagItem> {
    let mut items = Vec::new();
    for tag in tagged.tags() {
        let tag_type = tag_type_name(tag.tag_type());
        for item in tag.items() {
            let Some(value) = item_text(item.value()) else {
                continue;
            };
            items.push(AudioTagItem {
                tag_type: tag_type.to_string(),
                key: item_key_name(tag.tag_type(), item),
                value,
            });
        }
    }
    items
}

fn collect_pictures(tags: &[&Tag]) -> Vec<AudioPicture> {
    let mut pictures = Vec::new();
    for tag in tags {
        for picture in tag.pictures() {
            let kind = picture_kind(picture.pic_type());
            let data = picture.data().to_vec();
            let duplicated = pictures
                .iter()
                .any(|existing: &AudioPicture| existing.kind == kind && existing.data == data);
            if duplicated {
                continue;
            }
            let description = picture
                .description()
                .filter(|text| !text.trim().is_empty())
                .map(str::to_string);
            pictures.push(AudioPicture {
                mime_type: picture
                    .mime_type()
                    .map(|mime| mime.as_str().to_string())
                    .unwrap_or_else(|| "application/octet-stream".to_string()),
                kind,
                description,
                data,
            });
        }
    }
    pictures.sort_by_key(|picture| u8::from(picture.kind != "cover_front"));
    pictures
}

pub(crate) fn first_text(
    tags: &[&Tag],
    pick: impl Fn(&Tag) -> Option<std::borrow::Cow<'_, str>>,
) -> Option<String> {
    tags.iter().find_map(|tag| nonempty(pick(tag)))
}

pub(crate) fn first_key(tags: &[&Tag], key: ItemKey) -> Option<String> {
    tags.iter().find_map(|tag| {
        tag.get_string(key)
            .map(str::trim)
            .filter(|text| !text.is_empty())
            .map(str::to_string)
    })
}

pub(crate) fn first_number(tags: &[&Tag], pick: impl Fn(&Tag) -> Option<u32>) -> Option<u32> {
    tags.iter()
        .find_map(|tag| pick(tag).filter(|value| *value > 0))
}

fn nonempty(value: Option<std::borrow::Cow<'_, str>>) -> Option<String> {
    value
        .map(|text| text.trim().to_string())
        .filter(|text| !text.is_empty())
}

fn item_text(value: &ItemValue) -> Option<String> {
    match value {
        ItemValue::Text(text) | ItemValue::Locator(text) => {
            if text.trim().is_empty() {
                None
            } else {
                Some(text.clone())
            }
        }
        ItemValue::Binary(bytes) => Some(format!("[binary {} bytes]", bytes.len())),
    }
}

fn item_key_name(tag_type: TagType, item: &TagItem) -> String {
    let mut name = item
        .key()
        .map_key(tag_type)
        .map(str::to_string)
        .unwrap_or_else(|| format!("{:?}", item.key()));
    if !item.description().is_empty() {
        name.push('[');
        name.push_str(item.description());
        name.push(']');
    }
    name
}

fn duration_ms(duration: std::time::Duration) -> Option<u32> {
    if duration.is_zero() {
        return None;
    }
    u32::try_from(duration.as_millis())
        .ok()
        .filter(|value| *value > 0)
}

pub(crate) fn positive_u32(value: Option<u32>) -> Option<u32> {
    value.filter(|value| *value > 0)
}

pub(crate) fn positive_u8(value: Option<u8>) -> Option<u8> {
    value.filter(|value| *value > 0)
}

fn format_name(file_type: FileType) -> String {
    let name = match file_type {
        FileType::Aac => "aac",
        FileType::Aiff => "aiff",
        FileType::Ape => "ape",
        FileType::Dff => "dff",
        FileType::Dsf => "dsf",
        FileType::Flac => "flac",
        FileType::Mpeg => "mp3",
        FileType::Mp4 => "mp4",
        FileType::Mpc => "mpc",
        FileType::Opus => "opus",
        FileType::Vorbis => "ogg",
        FileType::Speex => "spx",
        FileType::Wav => "wav",
        FileType::WavPack => "wv",
        FileType::Custom(name) => return name.to_string(),
        _ => "unknown",
    };
    name.to_string()
}

fn tag_type_name(tag_type: TagType) -> &'static str {
    match tag_type {
        TagType::Ape => "ape",
        TagType::DffText => "dff_text",
        TagType::Id3v1 => "id3v1",
        TagType::Id3v2 => "id3v2",
        TagType::Lyrics3 => "lyrics3",
        TagType::Lyrics3v2 => "lyrics3v2",
        TagType::Mp4Ilst => "mp4",
        TagType::VorbisComments => "vorbis",
        TagType::RiffInfo => "riff_info",
        TagType::AiffText => "aiff_text",
        _ => "unknown",
    }
}

fn picture_kind(kind: PictureType) -> String {
    match kind {
        PictureType::Other => "other",
        PictureType::Icon => "icon",
        PictureType::OtherIcon => "other_icon",
        PictureType::CoverFront => "cover_front",
        PictureType::CoverBack => "cover_back",
        PictureType::Leaflet => "leaflet",
        PictureType::Media => "media",
        PictureType::LeadArtist => "lead_artist",
        PictureType::Artist => "artist",
        PictureType::Conductor => "conductor",
        PictureType::Band => "band",
        PictureType::Composer => "composer",
        PictureType::Lyricist => "lyricist",
        PictureType::RecordingLocation => "recording_location",
        PictureType::DuringRecording => "during_recording",
        PictureType::DuringPerformance => "during_performance",
        PictureType::ScreenCapture => "screen_capture",
        PictureType::BrightFish => "bright_fish",
        PictureType::Illustration => "illustration",
        PictureType::BandLogo => "band_logo",
        PictureType::PublisherLogo => "publisher_logo",
        PictureType::Undefined(code) => return format!("undefined_{code}"),
        _ => "other",
    }
    .to_string()
}

#[cfg(test)]
mod tests {
    use super::*;
    use lofty::config::WriteOptions;
    use lofty::file::{AudioFile, TaggedFileExt};
    use lofty::picture::{MimeType, Picture, PictureType};
    use lofty::prelude::Accessor;
    use lofty::probe::Probe;
    use lofty::tag::items::Timestamp;
    use lofty::tag::{ItemKey, Tag, TagType};
    use std::path::{Path, PathBuf};
    use std::time::{SystemTime, UNIX_EPOCH};

    struct TempFile {
        path: PathBuf,
    }

    impl TempFile {
        fn new(extension: &str) -> Self {
            let nanos = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap_or_default()
                .as_nanos();
            let path = std::env::temp_dir().join(format!(
                "aurora_tun_meta_{}_{nanos}.{extension}",
                std::process::id()
            ));
            Self { path }
        }
    }

    impl Drop for TempFile {
        fn drop(&mut self) {
            let _ = std::fs::remove_file(&self.path);
        }
    }

    fn write_pcm_wav(path: &Path) {
        let samples = 8_000u32;
        let data_len = samples * 2;
        let mut bytes = Vec::with_capacity(44 + data_len as usize);
        bytes.extend_from_slice(b"RIFF");
        bytes.extend_from_slice(&(36 + data_len).to_le_bytes());
        bytes.extend_from_slice(b"WAVEfmt ");
        bytes.extend_from_slice(&16u32.to_le_bytes());
        bytes.extend_from_slice(&1u16.to_le_bytes());
        bytes.extend_from_slice(&1u16.to_le_bytes());
        bytes.extend_from_slice(&8_000u32.to_le_bytes());
        bytes.extend_from_slice(&16_000u32.to_le_bytes());
        bytes.extend_from_slice(&2u16.to_le_bytes());
        bytes.extend_from_slice(&16u16.to_le_bytes());
        bytes.extend_from_slice(b"data");
        bytes.extend_from_slice(&data_len.to_le_bytes());
        bytes.resize(bytes.len() + data_len as usize, 0);
        std::fs::write(path, bytes).unwrap();
    }

    fn tag_wav(path: &Path) {
        write_pcm_wav(path);
        let mut tagged = Probe::open(path)
            .unwrap()
            .guess_file_type()
            .unwrap()
            .read()
            .unwrap();
        let mut tag = Tag::new(TagType::Id3v2);
        tag.set_title("Hello".to_string());
        tag.set_artist("Ada".to_string());
        tag.set_album("Aurora".to_string());
        tag.set_track(3);
        tag.set_track_total(10);
        tag.set_disk(1);
        tag.set_disk_total(2);
        tag.set_genre("Jazz".to_string());
        tag.set_comment("note".to_string());
        tag.set_date(Timestamp {
            year: 2024,
            month: Some(5),
            day: Some(1),
            hour: None,
            minute: None,
            second: None,
        });
        tag.insert_text(ItemKey::AlbumArtist, "Ensemble".to_string());
        tag.insert_text(ItemKey::Composer, "Lin".to_string());
        tag.insert_text(ItemKey::UnsyncLyrics, "la la".to_string());
        tag.push_picture(
            Picture::unchecked(vec![9, 8, 7])
                .pic_type(PictureType::CoverFront)
                .mime_type(MimeType::Png)
                .description("front")
                .build(),
        );
        tagged.insert_tag(tag);
        tagged
            .save_to_path(path, WriteOptions::new())
            .expect("写入测试标签");
    }

    #[test]
    fn reads_wav_metadata_and_cover() {
        let file = TempFile::new("wav");
        tag_wav(&file.path);
        let path = file.path.to_string_lossy().to_string();

        let metadata = read_metadata_sync(&path).unwrap();
        assert_eq!(metadata.format, "wav");
        assert_eq!(metadata.duration_ms, Some(1000));
        assert_eq!(metadata.sample_rate, Some(8000));
        assert_eq!(metadata.channels, Some(1));
        assert_eq!(metadata.bit_depth, Some(16));
        assert_eq!(metadata.title.as_deref(), Some("Hello"));
        assert_eq!(metadata.artist.as_deref(), Some("Ada"));
        assert_eq!(metadata.album.as_deref(), Some("Aurora"));
        assert_eq!(metadata.album_artist.as_deref(), Some("Ensemble"));
        assert_eq!(metadata.track_number, Some(3));
        assert_eq!(metadata.track_total, Some(10));
        assert_eq!(metadata.disc_number, Some(1));
        assert_eq!(metadata.disc_total, Some(2));
        assert_eq!(metadata.recording_date.as_deref(), Some("2024-05-01"));
        assert_eq!(metadata.year, Some(2024));
        assert_eq!(metadata.genre.as_deref(), Some("Jazz"));
        assert_eq!(metadata.composer.as_deref(), Some("Lin"));
        assert_eq!(metadata.comment.as_deref(), Some("note"));
        assert_eq!(metadata.lyrics.as_deref(), Some("la la"));
        assert!(metadata.has_picture);
        assert!(metadata.tags.iter().any(|item| item.value == "Hello"));

        let pictures = read_pictures_sync(&path).unwrap();
        assert_eq!(pictures.len(), 1);
        assert_eq!(pictures[0].kind, "cover_front");
        assert_eq!(pictures[0].mime_type, "image/png");
        assert_eq!(pictures[0].description.as_deref(), Some("front"));
        assert_eq!(pictures[0].data, vec![9, 8, 7]);
    }

    #[test]
    fn keeps_primary_tag_when_another_tag_is_shorter() {
        let file = TempFile::new("wav");
        write_pcm_wav(&file.path);
        let mut tagged = Probe::open(&file.path)
            .unwrap()
            .guess_file_type()
            .unwrap()
            .read()
            .unwrap();
        let mut id3v2 = Tag::new(TagType::Id3v2);
        id3v2.set_title("Full Title Name".to_string());
        let mut info = Tag::new(TagType::RiffInfo);
        info.set_title("Short".to_string());
        info.set_artist("Only Info".to_string());
        tagged.insert_tag(id3v2);
        tagged.insert_tag(info);
        tagged
            .save_to_path(&file.path, WriteOptions::new())
            .expect("写入两套标签");

        let metadata = read_metadata_sync(&file.path.to_string_lossy()).unwrap();
        assert_eq!(metadata.title.as_deref(), Some("Full Title Name"));
        assert_eq!(metadata.artist.as_deref(), Some("Only Info"));
    }

    #[test]
    fn reports_missing_and_empty_paths_without_failing_the_batch() {
        let file = TempFile::new("wav");
        tag_wav(&file.path);
        let good = file.path.to_string_lossy().to_string();
        let missing = file.path.with_extension("missing.wav");

        let error = read_metadata_sync("").unwrap_err();
        assert_eq!(error, "路径为空");
        assert!(read_metadata_sync(missing.to_str().unwrap()).is_err());

        let text = TempFile::new("txt");
        std::fs::write(&text.path, b"not audio").unwrap();
        assert!(read_metadata_sync(&text.path.to_string_lossy()).is_err());

        let results =
            read_metadata_batch_sync(vec![good.clone(), missing.to_string_lossy().to_string()]);
        assert_eq!(results.len(), 2);
        assert_eq!(results[0].path, good);
        assert!(results[0].metadata.is_some());
        assert!(results[0].error.is_none());
        assert!(results[1].metadata.is_none());
        assert!(results[1].error.is_some());
    }

    #[test]
    fn reads_library_cache_fields_and_keeps_missing_album_gain_empty() {
        let file = TempFile::new("wav");
        tag_wav(&file.path);
        let mut tagged = Probe::open(&file.path)
            .unwrap()
            .guess_file_type()
            .unwrap()
            .read()
            .unwrap();
        let tag = tagged.primary_tag_mut().unwrap();
        tag.insert_text(ItemKey::ReplayGainTrackGain, "-3.5 dB".to_string());
        tag.insert_text(ItemKey::ReplayGainTrackPeak, "0.75".to_string());
        tagged
            .save_to_path(&file.path, WriteOptions::new())
            .expect("写入 ReplayGain");

        let path = file.path.to_string_lossy().to_string();
        let results =
            crate::api::library_cache::read_library_cache_sync(vec![path.clone(), String::new()]);
        assert_eq!(results.len(), 2);

        let metadata = results[0].metadata.as_ref().unwrap();
        assert!(results[0].error.is_none());
        assert_eq!(metadata.format.as_deref(), Some("Wav"));
        assert_eq!(metadata.title, "Hello");
        assert_eq!(metadata.artist, "Ada");
        assert_eq!(metadata.album_artist.as_deref(), Some("Ensemble"));
        assert_eq!(metadata.album, "Aurora");
        assert_eq!(metadata.genre, "Jazz");
        assert_eq!(metadata.year, Some(2024));
        assert_eq!(metadata.track_number, 3);
        assert_eq!(metadata.track_total, 10);
        assert_eq!(metadata.disc_number, 1);
        assert_eq!(metadata.disc_total, 2);
        assert_eq!(metadata.comment.as_deref(), Some("note"));
        assert!((metadata.duration - 1.0).abs() < 0.001);
        assert_eq!(metadata.sample_rate, Some(8000));
        assert_eq!(metadata.channels, 1);
        assert_eq!(metadata.bit_depth, 16);
        assert_eq!(metadata.track_gain, Some(-3.5));
        assert_eq!(metadata.track_peak, Some(0.75));
        assert!(metadata.album_gain.is_none());
        assert!(metadata.album_peak.is_none());

        assert!(results[1].metadata.is_none());
        assert_eq!(results[1].error.as_deref(), Some("路径为空"));
    }
}
