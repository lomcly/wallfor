// Fixed, read-only OS queries. No user arguments are passed to a shell.
use serde_json::{Value, json};
use std::process::Command;

#[cfg(target_os = "windows")]
fn snapshot() -> Result<Value, String> {
    use std::os::windows::process::CommandExt;
    let root = std::env::var_os("SystemRoot").ok_or("Missing SystemRoot")?;
    let ps = std::path::PathBuf::from(root).join(r"System32\WindowsPowerShell\v1.0\powershell.exe");
    let out = Command::new(ps)
        .args(["-NoLogo", "-NoProfile", "-NonInteractive", "-Command", include_str!("windows.ps1")])
        .creation_flags(0x08000000) // CREATE_NO_WINDOW
        .output().map_err(|e| e.to_string())?;
    if !out.status.success() { return Err("Windows network query failed".into()); }
    serde_json::from_slice(&out.stdout).map_err(|e| e.to_string())
}

#[cfg(target_os = "macos")]
fn snapshot() -> Result<Value, String> {
    let mut errors = Vec::new();
    let mut query = |path: &str, args: &[&str]| {
        match Command::new(path).args(args).env("LC_ALL","C").output() {
            Ok(out) if out.status.success() => String::from_utf8_lossy(&out.stdout).into_owned(),
            _ => { errors.push(format!("Unavailable: {path} {}", args.join(" "))); String::new() }
        }
    };
    let raw = query("/sbin/ifconfig", &["-a"]);
    let mut interfaces = Vec::<Value>::new();
    for line in raw.lines() {
        let w: Vec<_> = line.split_whitespace().collect();
        if line.contains(": flags=") {
            interfaces.push(json!({"ifname":line.split(':').next(),"operstate":if line.contains("UP") {"UP"} else {"DOWN"},"addr_info":[]}));
        } else if let Some(item) = interfaces.last_mut() {
            if w.len() < 2 { continue; }
            let prefix = match w[0] {
                "inet" => w.get(3).and_then(|v| u32::from_str_radix(v.trim_start_matches("0x"),16).ok()).map(u32::count_ones),
                "inet6" => w.iter().position(|v| *v=="prefixlen").and_then(|i|w.get(i+1)?.parse().ok()),
                _ => continue,
            };
            item["addr_info"].as_array_mut().unwrap().push(json!({"local":w[1],"prefixlen":prefix}));
        }
    }
    let mut dns = Vec::new();
    for line in query("/usr/sbin/scutil", &["--dns"]).lines() {
        if line.trim_start().starts_with("nameserver[") {
            if let Some((_, ip)) = line.split_once(" : ") { dns.push(ip.trim().to_owned()); }
        }
    }
    dns.sort(); dns.dedup();
    let mut routes = |family: &str| {
        let text = query("/usr/sbin/netstat", &["-rn","-f",family]);
        if text.is_empty() { return Value::Null; }
        Value::Array(text.lines().filter_map(|line| {
            let w: Vec<_> = line.split_whitespace().collect();
            if w.len()<4 || w[0]!="default" { return None; }
            Some(json!({"dev":w[3],"gateway":w[1]}))
        }).collect())
    };
    let v4 = routes("inet");
    let v6 = routes("inet6");
    let fw = query("/usr/libexec/ApplicationFirewall/socketfilterfw", &["--getglobalstate"]);
    let sip = query("/usr/bin/csrutil", &["status"]);
    Ok(json!({"network":{"interfaces":interfaces,"dns":dns,"routes4":v4,"routes6":v6,
        "networkManager":"macOS System Configuration","errors":errors},
        "security":{"firewallLabel":"Firewall","firewallText":fw.trim(),"platformLabel":"SIP","platformText":sip.trim()}}))
}

pub fn audit() -> Value {
    let mut result = snapshot().unwrap_or_else(|e| json!({"network":{"errors":[e]},"security":{}}));
    let settings = crate::storage::settings::Settings::get();
    result["searchUrl"] = json!(settings.search_url);
    result["refreshInterval"] = json!(settings.refresh_interval_ms);
    result
}
