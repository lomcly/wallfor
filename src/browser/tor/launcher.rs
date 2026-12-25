#[cfg(target_os = "linux")]
use std::{
    fs,
    os::unix::fs::PermissionsExt,
    path::{Path, PathBuf},
};

#[cfg(target_os = "linux")]
pub fn validate(value: &str) -> Result<PathBuf, &'static str> {
    let path = Path::new(value);
    if !path.is_absolute()
        || path.file_name().and_then(|name| name.to_str()) != Some("start-tor-browser.desktop")
    {
        return Err("Выберите start-tor-browser.desktop из каталога Tor Browser");
    }
    let canonical = path
        .canonicalize()
        .map_err(|_| "Лаунчер Tor Browser не найден")?;
    let metadata = fs::metadata(&canonical).map_err(|_| "Лаунчер Tor Browser недоступен")?;
    let parent = canonical.parent().ok_or("Каталог Tor Browser недоступен")?;
    if !metadata.is_file()
        || metadata.permissions().mode() & 0o111 == 0
        || !parent.join("Browser/start-tor-browser").is_file()
    {
        return Err("Нужен исполняемый лаунчер из распакованного Tor Browser");
    }
    Ok(canonical)
}

#[cfg(target_os = "linux")]
pub fn discover(data: &Path, home: &Path, downloads: &Path) -> Option<PathBuf> {
    let launcher = "start-tor-browser.desktop";
    let arch = if std::env::consts::ARCH == "x86" {
        "i686"
    } else {
        std::env::consts::ARCH
    };
    let candidates = [
        data.join("torbrowser/tbb")
            .join(arch)
            .join("tor-browser")
            .join(launcher),
        data.join("tor-browser").join(launcher),
        home.join("tor-browser").join(launcher),
        downloads.join("tor-browser").join(launcher),
        Path::new("/opt/tor-browser").join(launcher),
        Path::new("/usr/local/share/tor-browser").join(launcher),
    ];
    candidates
        .iter()
        .find_map(|path| validate(path.to_str()?).ok())
}

#[cfg(not(target_os = "linux"))]
use std::path::{Path, PathBuf};

#[cfg(target_os = "windows")]
const EXECUTABLE: &str = "Browser/firefox.exe";
#[cfg(target_os = "macos")]
const EXECUTABLE: &str = "Contents/MacOS/firefox";

#[cfg(not(target_os = "linux"))]
pub fn validate(value: &str) -> Result<PathBuf, &'static str> {
    let path = Path::new(value);
    if !path.is_absolute() || !path.ends_with(EXECUTABLE) || !path.is_file() {
        return Err("Выберите исполняемый файл Tor Browser");
    }
    let root = path.parent().unwrap();
    #[cfg(target_os = "windows")]
    let companion = root.join("TorBrowser/Tor/tor.exe");
    #[cfg(target_os = "macos")]
    let companion = root.join("Tor/tor");
    if !companion.is_file() {
        return Err("Не найдены компоненты Tor Browser");
    }
    Ok(path.to_owned())
}

#[cfg(not(target_os = "linux"))]
pub fn discover(data: &Path, home: &Path, downloads: &Path) -> Option<PathBuf> {
    #[cfg(target_os = "windows")]
    let folders = [home.join("Desktop/Tor Browser"), data.join("Tor Browser"),
                   downloads.join("Tor Browser"), home.join("Tor Browser")];
    #[cfg(target_os = "macos")]
    let folders = [PathBuf::from("/Applications/Tor Browser.app"), home.join("Applications/Tor Browser.app"),
                   downloads.join("Tor Browser.app"), data.join("Tor Browser.app")];
    folders.iter().find_map(|dir| validate(dir.join(EXECUTABLE).to_str()?).ok())
}
