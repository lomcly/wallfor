#[cfg(any(target_os = "windows", target_os = "macos"))]
#[path = "desktop.rs"]
pub mod reports;
#[cfg(not(any(target_os = "windows", target_os = "macos")))]
pub mod reports;
