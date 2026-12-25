use crate::{firewall, system::processes::read};
use serde_json::{Value, json};
use std::thread;

pub fn audit() -> Value {
    thread::scope(|scope| {
        let firewall = scope.spawn(firewall::state);
        let selinux = match read("/usr/sbin/getenforce", &[]).as_deref() {
            Ok("Enforcing") => "enforcing",
            Ok("Permissive") => "permissive",
            Ok("Disabled") => "disabled",
            _ => "unknown",
        };
        json!({"firewall": firewall.join().unwrap(), "selinux": selinux})
    })
}
