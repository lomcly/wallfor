use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Profile {
    pub id: String,
    pub name: String,
    pub temporary: bool,
    #[serde(default = "enabled")]
    pub credential_guard: bool,
    #[serde(default)]
    pub canvas_allowed: bool,
    #[serde(default)]
    pub webgl_allowed: bool,
    #[serde(default = "enabled")]
    pub public_webrtc: bool,
    #[serde(default)]
    pub user_agent: String,
    #[serde(default)]
    pub accept_language: String,
    #[serde(default)]
    pub proxy: String,
    #[serde(default)]
    pub tor_route: bool,
    #[serde(default)]
    pub platform_hint: String,
    #[serde(default)]
    pub fingerprint_preset: String,
    #[serde(default)]
    pub mobile_hint: bool,
    #[serde(default = "enabled")]
    pub detailed_hints: bool,
    #[serde(default)]
    pub permission_defaults: BTreeMap<String, SitePermission>,
    #[serde(default)]
    pub site_permissions: BTreeMap<String, BTreeMap<String, SitePermission>>,
}

fn enabled() -> bool {
    true
}

#[derive(Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum SitePermission {
    Ask,
    Block,
    Allow,
}
