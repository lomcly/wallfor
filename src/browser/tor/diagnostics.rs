use crate::system::processes::read;

pub fn daemon_state() -> &'static str {
    let output = read(
        "/usr/bin/systemctl",
        &[
            "show",
            "tor.service",
            "tor@default.service",
            "--property=LoadState,ActiveState,SubState",
        ],
    );
    if let Ok(units) = output {
        if units.split("\n\n").any(|unit| {
            unit.lines().any(|line| line == "LoadState=loaded")
                && unit.lines().any(|line| line == "ActiveState=active")
                && unit.lines().any(|line| line == "SubState=running")
        }) {
            "active"
        } else if units.lines().any(|line| line == "LoadState=loaded") {
            "inactive"
        } else if units.lines().any(|line| line == "LoadState=not-found") {
            "missing"
        } else {
            "unknown"
        }
    } else {
        "unknown"
    }
}
