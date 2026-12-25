use crate::{browser::tor, network, security, storage::settings::Settings};
use serde_json::{Value, json};
use std::thread;

pub fn audit() -> Value {
    thread::scope(|scope| {
        let network = scope.spawn(network::snapshot);
        let tor_daemon = scope.spawn(tor::diagnostics::daemon_state);
        let security = security::audit();
        let config = Settings::get();
        json!({
            "network": network.join().unwrap(),
            "security": security,
            "torDaemon": tor_daemon.join().unwrap(),
            "searchUrl": config.search_url,
            "refreshInterval": config.refresh_interval_ms,
        })
    })
}
