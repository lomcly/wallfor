use serde::Deserialize;
use std::sync::LazyLock;

#[derive(Deserialize)]
pub struct Settings {
    pub default_workspace: String,
    pub default_profile: String,
    pub search_url: String,
    pub refresh_interval_ms: u32,
    pub remember_history: bool,
    pub tor_launcher: String,
}

static SETTINGS: LazyLock<Settings> = LazyLock::new(|| {
    toml::from_str(concat!(
        include_str!("../../config/default.toml"),
        "\n",
        include_str!("../../config/browser.toml"),
        "\n",
        include_str!("../../config/network.toml"),
        "\n",
        include_str!("../../config/privacy.toml"),
        "\n",
        include_str!("../../config/security.toml"),
    ))
    .expect("Wallfor build-time configuration must be valid")
});

impl Settings {
    pub fn get() -> &'static Self {
        &SETTINGS
    }
}
