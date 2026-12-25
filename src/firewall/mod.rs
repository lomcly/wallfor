use crate::system::processes::read;

pub fn state() -> &'static str {
    match read("/usr/bin/firewall-cmd", &["--state"]).as_deref() {
        Ok("running") => "running",
        Err(error) if error.contains("exit status: 252") || error.contains("not running") => {
            "stopped"
        }
        _ => {
            match read(
                "/usr/bin/busctl",
                &[
                    "--system",
                    "call",
                    "org.freedesktop.DBus",
                    "/org/freedesktop/DBus",
                    "org.freedesktop.DBus",
                    "NameHasOwner",
                    "s",
                    "org.fedoraproject.FirewallD1",
                ],
            )
            .as_deref()
            {
                Ok("b false") => "stopped",
                _ => "unknown",
            }
        }
    }
}
