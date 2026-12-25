use crate::{profiles::Profile, storage::settings::Settings};
use serde::{Deserialize, Serialize};
use std::collections::HashSet;

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct State {
    pub version: u32,
    pub workspaces: Vec<Workspace>,
    pub profiles: Vec<Profile>,
    pub current_workspace: String,
    pub horizontal_tabs: bool,
    pub sidebar: bool,
    pub remember_history: bool,
    pub tor_launcher: String,
    #[serde(default)]
    pub search_engine: String,
    #[serde(default)]
    pub bookmarks: Vec<Bookmark>,
    #[serde(default)]
    pub download_directory: String,
    #[serde(default)]
    pub ask_download_path: bool,
    #[serde(default)]
    pub security_level: String,
}

#[derive(Serialize, Deserialize, Clone)]
#[serde(rename_all = "camelCase")]
pub struct Bookmark {
    pub id: String,
    pub title: String,
    pub url: String,
    #[serde(default)]
    pub created_at: String,
}

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Workspace {
    pub id: String,
    pub name: String,
    pub profile_id: String,
    pub tabs: Vec<Tab>,
    pub active: String,
    pub split: Vec<String>,
    pub history: Vec<Tab>,
}

#[derive(Serialize, Deserialize, Clone)]
pub struct Tab {
    pub id: String,
    pub title: String,
    pub url: String,
    #[serde(default)]
    pub icon: String,
}

impl Tab {
    pub fn blank(id: String) -> Self {
        Self {
            id,
            title: "Новая вкладка".into(),
            url: String::new(),
            icon: String::new(),
        }
    }
}

pub fn default_state() -> State {
    let defaults = Settings::get();
    State {
        version: 1,
        workspaces: vec![Workspace {
            id: "personal".into(),
            name: defaults.default_workspace.clone(),
            profile_id: "default".into(),
            tabs: vec![Tab::blank("first".into())],
            active: "first".into(),
            split: vec![],
            history: vec![],
        }],
        profiles: vec![Profile {
            id: "default".into(),
            name: defaults.default_profile.clone(),
            temporary: false,
            credential_guard: true,
            canvas_allowed: false,
            webgl_allowed: false,
            public_webrtc: true,
            user_agent: String::new(),
            accept_language: String::new(),
            proxy: "socks5://127.0.0.1:9050".into(),
            tor_route: true,
            platform_hint: String::new(),
            fingerprint_preset: String::new(),
            mobile_hint: false,
            detailed_hints: true,
            permission_defaults: Default::default(),
            site_permissions: Default::default(),
        }],
        current_workspace: "personal".into(),
        horizontal_tabs: false,
        sidebar: true,
        remember_history: defaults.remember_history,
        tor_launcher: defaults.tor_launcher.clone(),
        search_engine: String::new(),
        bookmarks: vec![],
        download_directory: String::new(),
        ask_download_path: false,
        security_level: "safer".into(),
    }
}

impl State {
    pub fn prepare_for_storage(&mut self) -> Result<(), &'static str> {
        if self.version != 1 || self.profiles.is_empty() || self.workspaces.is_empty() {
            return Err("Неизвестная или неполная версия сессии");
        }
        let mut profile_ids = HashSet::new();
        for profile in &self.profiles {
            if !valid_id(&profile.id) || !profile_ids.insert(profile.id.as_str()) {
                return Err("Некорректный идентификатор профиля");
            }
        }
        let mut workspace_ids = HashSet::new();
        let mut tab_ids = HashSet::new();
        for workspace in &mut self.workspaces {
            if !valid_id(&workspace.id) || !workspace_ids.insert(workspace.id.clone()) {
                return Err("Некорректный идентификатор пространства");
            }
            let Some(profile) = self
                .profiles
                .iter()
                .find(|item| item.id == workspace.profile_id)
            else {
                return Err("Профиль пространства отсутствует");
            };
            if profile.temporary {
                workspace.tabs.clear();
                workspace.history.clear();
            }
            if !self.remember_history {
                workspace.history.clear();
            }
            if workspace.tabs.is_empty() {
                workspace
                    .tabs
                    .push(Tab::blank(format!("restore-{}", workspace.id)));
            }
            if workspace
                .tabs
                .iter()
                .any(|tab| !valid_id(&tab.id) || !tab_ids.insert(tab.id.clone()))
            {
                return Err("Некорректный идентификатор вкладки");
            }
            if !workspace.tabs.iter().any(|tab| tab.id == workspace.active) {
                workspace.active.clone_from(&workspace.tabs[0].id);
            }
            let mut split_ids = HashSet::new();
            workspace.split.retain(|id| {
                workspace.tabs.iter().any(|tab| tab.id == *id) && split_ids.insert(id.clone())
            });
            workspace.split.truncate(3);
            if workspace.split.len() < 2 || !workspace.split.contains(&workspace.active) {
                workspace.split.clear();
            }
        }
        if !workspace_ids.contains(&self.current_workspace) {
            self.current_workspace.clone_from(&self.workspaces[0].id);
        }
        for profile in &mut self.profiles {
            if profile.temporary {
                profile.site_permissions.clear();
            }
        }
        self.bookmarks.retain(|item| valid_id(&item.id) && !item.url.trim().is_empty());
        self.bookmarks.truncate(500);
        Ok(())
    }
}

fn valid_id(id: &str) -> bool {
    !id.is_empty()
        && id.len() <= 100
        && id
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || matches!(byte, b'-' | b'_'))
}
