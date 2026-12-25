use serde_json::{Value, json};
use wallfor::{app::commands::dispatch, profiles::SitePermission, workspace::session::default_state};

#[test]
fn temporary_workspace_is_redacted_before_persistence() {
    let mut state = default_state();
    state.profiles[0].temporary = true;
    state.profiles[0].site_permissions
        .entry("https://private-origin.test".into())
        .or_default()
        .insert("camera".into(), SitePermission::Ask);
    let workspace = &mut state.workspaces[0];
    workspace.tabs[0].url = "https://example.test/temporary-address".into();
    workspace.history.push(workspace.tabs[0].clone());

    state.prepare_for_storage().unwrap();
    let stored = serde_json::to_string(&state).unwrap();
    assert!(!stored.contains("temporary-address"));
    assert!(!stored.contains("private-origin.test"));
    assert_eq!(state.workspaces[0].active, state.workspaces[0].tabs[0].id);
    assert!(state.workspaces[0].history.is_empty());
}

#[test]
fn stale_split_and_foreign_active_tab_are_discarded() {
    let mut state = default_state();
    state.workspaces[0].split = vec!["first".into(), "removed".into()];
    state.workspaces[0].active = "other-workspace".into();

    state.prepare_for_storage().unwrap();
    assert_eq!(state.workspaces[0].active, "first");
    assert!(state.workspaces[0].split.is_empty());
}

#[test]
fn legacy_profiles_start_with_restricted_fingerprint_surfaces() {
    let response: Value = dispatch(json!({"command": "defaults"}));
    let mut state = response["state"].clone();
    let profile = state["profiles"][0].as_object_mut().unwrap();
    profile.remove("credentialGuard");
    profile.remove("canvasAllowed");
    profile.remove("webglAllowed");
    profile.remove("publicWebrtc");

    let decoded: wallfor::workspace::session::State = serde_json::from_value(state).unwrap();
    assert!(decoded.profiles[0].credential_guard);
    assert!(decoded.profiles[0].public_webrtc);
    assert!(!decoded.profiles[0].canvas_allowed);
    assert!(!decoded.profiles[0].webgl_allowed);
}

#[test]
fn bookmarks_and_search_engine_persist() {
    let mut state = default_state();
    state.search_engine = "https://search.brave.com/search?q=".into();
    state.bookmarks.push(wallfor::workspace::session::Bookmark {
        id: "bm1".into(),
        title: "Test Site".into(),
        url: "https://example.com".into(),
        created_at: "2026-12-24 01:00".into(),
    });

    state.prepare_for_storage().unwrap();
    let stored = serde_json::to_string(&state).unwrap();
    assert!(stored.contains("search.brave.com"));
    assert!(stored.contains("Test Site"));

    let restored: wallfor::workspace::session::State = serde_json::from_str(&stored).unwrap();
    assert_eq!(restored.search_engine, "https://search.brave.com/search?q=");
    assert_eq!(restored.bookmarks.len(), 1);
    assert_eq!(restored.bookmarks[0].title, "Test Site");
}

#[test]
fn download_settings_persist() {
    let mut state = default_state();
    state.download_directory = "/custom/downloads".into();
    state.ask_download_path = true;

    state.prepare_for_storage().unwrap();
    let stored = serde_json::to_string(&state).unwrap();
    assert!(stored.contains("/custom/downloads"));
    assert!(stored.contains("askDownloadPath"));

    let restored: wallfor::workspace::session::State = serde_json::from_str(&stored).unwrap();
    assert_eq!(restored.download_directory, "/custom/downloads");
    assert!(restored.ask_download_path);
}

#[test]
fn replace_session_in_unicode_directory() {
    let dir = std::env::temp_dir().join(format!("Wallfor тест {}", std::process::id()));
    let file = dir.join("session.json");
    let mut state = default_state();
    wallfor::storage::save(&file, &json!(state)).unwrap();
    state.workspaces[0].name = "Пример".into();
    wallfor::storage::save(&file, &json!(state)).unwrap();
    assert_eq!(wallfor::storage::load(&file).unwrap().workspaces[0].name, "Пример");
    std::fs::remove_file(file).unwrap();
    std::fs::remove_dir(dir).unwrap();
}
