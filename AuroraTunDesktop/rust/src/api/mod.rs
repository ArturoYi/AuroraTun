pub mod library_cache;
pub mod metadata;

/// 初始化日志和 panic 输出。由 `RustLib.init` 在启动时调用。
#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}
