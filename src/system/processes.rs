use std::process::{Command, Stdio};

pub fn read(program: &str, args: &[&str]) -> Result<String, String> {
    let output = Command::new("/usr/bin/timeout")
        .args(["--kill-after=1s", "3s", program])
        .args(args)
        .env("LC_ALL", "C")
        .stdin(Stdio::null())
        .output()
        .map_err(|error| error.to_string())?;
    if output.status.success() {
        Ok(String::from_utf8_lossy(&output.stdout).trim().to_owned())
    } else {
        let details = String::from_utf8_lossy(&output.stderr);
        Err(if details.trim().is_empty() {
            format!("{program}: {}", output.status)
        } else {
            details
                .lines()
                .next()
                .unwrap_or_default()
                .chars()
                .take(240)
                .collect()
        })
    }
}
