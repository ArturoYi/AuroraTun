use std::panic::{catch_unwind, AssertUnwindSafe};
use std::path::Path;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::mpsc;

use lofty::config::ParseOptions;
use lofty::file::{AudioFile, FileType, TaggedFile, TaggedFileExt};
use lofty::prelude::*;
use lofty::tag::{ItemKey, Tag};

use super::metadata::{
    first_key, first_number, first_text, open_tagged_with, ordered_tags, positive_u32, positive_u8,
};

/// 同时打开的音频文件数。
///
/// 封面不读，但每个文件的标签仍会进内存。并发再高，多个大标签会叠在一起。
/// 4 路够喂满本地磁盘上的小块读取，峰值也只停在少数几个文件上。
const MAX_LIBRARY_READERS: usize = 4;

/// 曲库缓存用的精简元数据。
///
/// 不带原始标签、歌词和封面。这些内容体积大，批量扫描时不需要落库。
#[derive(Debug)]
pub struct LibraryCacheMetadata {
    pub path: String,
    pub title: String,
    /// 曲目艺人。多人用 `/` 连接。
    pub artist: String,
    /// 专辑艺人。没有就是空，展示时再回退到 [artist]。
    pub album_artist: Option<String>,
    pub album: String,
    pub genre: String,
    /// 标签里的年份。没有就是空。
    pub year: Option<u32>,
    /// 碟号。没有就是 0。
    pub disc_number: u32,
    /// 总碟数。没有就是 0。
    pub disc_total: u32,
    /// 曲目号。没有就是 0。
    pub track_number: u32,
    /// 该碟总曲数。没有就是 0。
    pub track_total: u32,
    pub comment: Option<String>,
    /// 时长，单位秒。读不到就是 0。
    pub duration: f64,
    /// 音频码率，单位 kbps。没有就是空。
    pub bitrate: Option<u32>,
    /// 采样率，单位 Hz。没有就是空。
    pub sample_rate: Option<u32>,
    /// 位深。读不到时按 16；DSD 为 1。
    pub bit_depth: u8,
    /// 声道数。读不到就是 0。
    pub channels: u8,
    /// 容器名，例如 `Flac`、`Mpeg`、`Aac`。
    pub format: Option<String>,
    /// ReplayGain 曲目增益，单位 dB。没有就是空，不用 0 代替。
    pub track_gain: Option<f64>,
    /// ReplayGain 曲目峰值。没有就是空，不用 1.0 代替。
    pub track_peak: Option<f64>,
    /// ReplayGain 专辑增益，单位 dB。没有就是空。
    pub album_gain: Option<f64>,
    /// ReplayGain 专辑峰值。没有就是空。
    pub album_peak: Option<f64>,
}

/// 批量读取的一条结果。单个文件失败不会让整批中断。
#[derive(Debug)]
pub struct LibraryCacheResult {
    pub path: String,
    pub metadata: Option<LibraryCacheMetadata>,
    pub error: Option<String>,
}

/// 读取一批音频的曲库字段。
///
/// 调用方应先去掉已经入库的路径。这里只负责读取给出的文件。
/// 同时解析的文件不超过 4 个，并且不读取封面。
/// 只有读取任务本身中断时才返回错误。
pub async fn read_library_cache(paths: Vec<String>) -> Result<Vec<LibraryCacheResult>, String> {
    blocking(move || read_library_cache_sync(paths)).await
}

pub(crate) fn read_library_cache_sync(paths: Vec<String>) -> Vec<LibraryCacheResult> {
    if paths.len() <= 1 {
        return paths.iter().map(|path| read_one(path)).collect();
    }

    let workers = std::thread::available_parallelism()
        .map(|count| count.get())
        .unwrap_or(1)
        .clamp(1, MAX_LIBRARY_READERS)
        .min(paths.len());
    let next = AtomicUsize::new(0);
    let (tx, rx) = mpsc::channel();
    let paths = &paths;
    let next = &next;

    let mut ordered = std::thread::scope(|scope| {
        for _ in 0..workers {
            let tx = tx.clone();
            scope.spawn(move || loop {
                let index = next.fetch_add(1, Ordering::Relaxed);
                if index >= paths.len() {
                    break;
                }
                let result = read_one(&paths[index]);
                if tx.send((index, result)).is_err() {
                    break;
                }
            });
        }
        drop(tx);

        let mut ordered: Vec<Option<LibraryCacheResult>> = Vec::with_capacity(paths.len());
        ordered.resize_with(paths.len(), || None);
        while let Ok((index, result)) = rx.recv() {
            ordered[index] = Some(result);
        }
        ordered
    });

    for (index, slot) in ordered.iter_mut().enumerate() {
        if slot.is_none() {
            *slot = Some(LibraryCacheResult {
                path: paths[index].clone(),
                metadata: None,
                error: Some("读取时发生内部错误".to_string()),
            });
        }
    }
    ordered.into_iter().flatten().collect()
}

async fn blocking<T: Send + 'static>(
    task: impl FnOnce() -> T + Send + 'static,
) -> Result<T, String> {
    flutter_rust_bridge::spawn_blocking_with(task, ())
        .await
        .map_err(|err| format!("读取任务中断：{err}"))
}

fn read_one(path: &str) -> LibraryCacheResult {
    let outcome = catch_unwind(AssertUnwindSafe(|| read_sync(path)));
    match outcome {
        Ok(Ok(metadata)) => LibraryCacheResult {
            path: path.to_string(),
            metadata: Some(metadata),
            error: None,
        },
        Ok(Err(message)) => LibraryCacheResult {
            path: path.to_string(),
            metadata: None,
            error: Some(message),
        },
        Err(_) => LibraryCacheResult {
            path: path.to_string(),
            metadata: None,
            error: Some("读取时发生内部错误".to_string()),
        },
    }
}

fn read_sync(path: &str) -> Result<LibraryCacheMetadata, String> {
    let options = ParseOptions::new().read_cover_art(false);
    let tagged = open_tagged_with(path, options)?;
    Ok(library_from(path, &tagged))
}

fn library_from(path: &str, tagged: &TaggedFile) -> LibraryCacheMetadata {
    let properties = tagged.properties();
    let file_type = tagged.file_type();
    let tags = ordered_tags(tagged);
    LibraryCacheMetadata {
        path: path.to_string(),
        title: title_of(path, &tags),
        artist: artist_line(&tags),
        album_artist: album_artist(&tags),
        album: first_text(&tags, |tag| tag.album()).unwrap_or_default(),
        genre: first_text(&tags, |tag| tag.genre()).unwrap_or_default(),
        year: year_of(&tags),
        disc_number: first_number(&tags, |tag| tag.disk()).unwrap_or(0),
        disc_total: first_number(&tags, |tag| tag.disk_total()).unwrap_or(0),
        track_number: first_number(&tags, |tag| tag.track()).unwrap_or(0),
        track_total: first_number(&tags, |tag| tag.track_total()).unwrap_or(0),
        comment: first_text(&tags, |tag| tag.comment()),
        duration: duration_seconds(properties.duration()),
        bitrate: positive_u32(properties.audio_bitrate())
            .or_else(|| positive_u32(properties.overall_bitrate())),
        sample_rate: positive_u32(properties.sample_rate()),
        bit_depth: bit_depth_for(file_type, positive_u8(properties.bit_depth())),
        channels: positive_u8(properties.channels()).unwrap_or(0),
        format: container_name(file_type),
        track_gain: replay_value(&tags, ItemKey::ReplayGainTrackGain),
        track_peak: replay_value(&tags, ItemKey::ReplayGainTrackPeak),
        album_gain: replay_value(&tags, ItemKey::ReplayGainAlbumGain),
        album_peak: replay_value(&tags, ItemKey::ReplayGainAlbumPeak),
    }
}

fn title_of(path: &str, tags: &[&Tag]) -> String {
    first_text(tags, |tag| tag.title()).unwrap_or_else(|| file_title(path))
}

fn file_title(path: &str) -> String {
    Path::new(path)
        .file_stem()
        .map(|stem| stem.to_string_lossy().trim().to_string())
        .filter(|text| !text.is_empty())
        .unwrap_or_else(|| "未命名".to_string())
}

fn artist_line(tags: &[&Tag]) -> String {
    join_people(&people(tags, ItemKey::TrackArtists, ItemKey::TrackArtist))
}

fn album_artist(tags: &[&Tag]) -> Option<String> {
    let people = people(tags, ItemKey::AlbumArtists, ItemKey::AlbumArtist);
    if people.is_empty() {
        None
    } else {
        Some(join_people(&people))
    }
}

/// 同一套标签里的人名。优先用复数键；没有再退回单数键。
///
/// 只取优先级最高、且确实有值的那一套标签，避免 ID3v1 的截断值拼进来。
/// 一个值里的空字符会拆开。不按 `/` 拆，避免把 `AC/DC` 拆成两个人。
fn people(tags: &[&Tag], plural: ItemKey, single: ItemKey) -> Vec<String> {
    let values = strings_of(tags, plural);
    let values = if values.is_empty() {
        strings_of(tags, single)
    } else {
        values
    };
    let mut people = Vec::new();
    for value in values {
        for part in value.split('\0') {
            let part = part.trim();
            if part.is_empty() || people.iter().any(|existing| existing == part) {
                continue;
            }
            people.push(part.to_string());
        }
    }
    people
}

fn strings_of(tags: &[&Tag], key: ItemKey) -> Vec<String> {
    for tag in tags {
        let values: Vec<String> = tag
            .get_strings(key)
            .map(str::trim)
            .filter(|text| !text.is_empty())
            .map(str::to_string)
            .collect();
        if !values.is_empty() {
            return values;
        }
    }
    Vec::new()
}

fn join_people(people: &[String]) -> String {
    people.join("/")
}

fn year_of(tags: &[&Tag]) -> Option<u32> {
    tags.iter().find_map(|tag| {
        let year = u32::from(tag.date()?.year);
        (year > 0).then_some(year)
    })
}

fn duration_seconds(duration: std::time::Duration) -> f64 {
    if duration.is_zero() {
        0.0
    } else {
        duration.as_secs_f64()
    }
}

fn bit_depth_for(file_type: FileType, reported: Option<u8>) -> u8 {
    match file_type {
        FileType::Dff | FileType::Dsf => 1,
        _ => reported.unwrap_or(16),
    }
}

fn container_name(file_type: FileType) -> Option<String> {
    let name = match file_type {
        FileType::Aac => "Aac",
        FileType::Aiff => "Aiff",
        FileType::Ape => "Ape",
        FileType::Dff => "Dff",
        FileType::Dsf => "Dsf",
        FileType::Flac => "Flac",
        FileType::Mpeg => "Mpeg",
        FileType::Mp4 => "Mp4",
        FileType::Mpc => "Mpc",
        FileType::Opus => "Opus",
        FileType::Vorbis => "Vorbis",
        FileType::Speex => "Speex",
        FileType::Wav => "Wav",
        FileType::WavPack => "WavPack",
        FileType::Custom(name) => {
            let trimmed = name.trim();
            if trimmed.is_empty() {
                return None;
            }
            return Some(trimmed.to_string());
        }
        _ => return None,
    };
    Some(name.to_string())
}

fn replay_value(tags: &[&Tag], key: ItemKey) -> Option<f64> {
    parse_replay(&first_key(tags, key)?)
}

/// 取出 ReplayGain 文本里的数字。`"-6.21 dB"` 得到 `-6.21`。
///
/// 空文本和无法解析的文本都是“没有”，包括看起来像 0 或 1 的占位写法之外的垃圾值。
/// 标签里真实的 `0 dB` 会保留为 0。
fn parse_replay(text: &str) -> Option<f64> {
    let trimmed = text.trim();
    if trimmed.is_empty() {
        return None;
    }
    let bytes = trimmed.as_bytes();
    let mut end = 0;
    if bytes[0] == b'+' || bytes[0] == b'-' {
        end = 1;
    }
    let mut saw_digit = false;
    let mut saw_dot = false;
    while end < bytes.len() {
        let byte = bytes[end];
        if byte.is_ascii_digit() {
            saw_digit = true;
            end += 1;
        } else if byte == b'.' && !saw_dot {
            saw_dot = true;
            end += 1;
        } else {
            break;
        }
    }
    if !saw_digit {
        return None;
    }
    let value = trimmed[..end].parse::<f64>().ok()?;
    value.is_finite().then_some(value)
}

#[cfg(test)]
mod tests {
    use super::*;
    use lofty::tag::{ItemValue, TagItem, TagType};

    #[test]
    fn joins_distinct_artists_and_parses_replay_gain() {
        let mut tag = Tag::new(TagType::VorbisComments);
        assert!(tag.push(TagItem::new(
            ItemKey::TrackArtist,
            ItemValue::Text("Ada".to_string()),
        )));
        assert!(tag.push(TagItem::new(
            ItemKey::TrackArtist,
            ItemValue::Text("Grace".to_string()),
        )));
        assert!(tag.push(TagItem::new(
            ItemKey::TrackArtist,
            ItemValue::Text("Ada\0Grace".to_string()),
        )));
        assert_eq!(artist_line(&[&tag]), "Ada/Grace");
        assert_eq!(album_artist(&[&tag]), None);

        tag.insert_text(ItemKey::AlbumArtist, "Ensemble".to_string());
        assert_eq!(album_artist(&[&tag]).as_deref(), Some("Ensemble"));

        let mut plural = Tag::new(TagType::VorbisComments);
        assert!(plural.push(TagItem::new(
            ItemKey::TrackArtists,
            ItemValue::Text("Ensemble".to_string()),
        )));
        assert!(plural.push(TagItem::new(
            ItemKey::TrackArtist,
            ItemValue::Text("Ada".to_string()),
        )));
        assert_eq!(artist_line(&[&plural]), "Ensemble");

        tag.insert_text(ItemKey::ReplayGainTrackGain, "-6.21 dB".to_string());
        tag.insert_text(ItemKey::ReplayGainAlbumPeak, "1.0".to_string());
        let gain = replay_value(&[&tag], ItemKey::ReplayGainTrackGain).unwrap();
        assert!((gain + 6.21).abs() < 1e-9);
        assert_eq!(
            replay_value(&[&tag], ItemKey::ReplayGainAlbumPeak),
            Some(1.0)
        );
        assert_eq!(replay_value(&[&tag], ItemKey::ReplayGainTrackPeak), None);
        assert_eq!(parse_replay("0 dB"), Some(0.0));
        assert_eq!(parse_replay("nan"), None);
        assert_eq!(parse_replay(""), None);
        assert_eq!(parse_replay("dB"), None);

        assert_eq!(bit_depth_for(FileType::Dsf, Some(8)), 1);
        assert_eq!(bit_depth_for(FileType::Dff, None), 1);
        assert_eq!(bit_depth_for(FileType::Flac, None), 16);
        assert_eq!(bit_depth_for(FileType::Flac, Some(24)), 24);
    }
}
