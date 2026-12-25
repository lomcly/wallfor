use crate::system::processes::read;
use serde_json::{Value, json};
use std::{fs, thread};

pub fn snapshot() -> Value {
    thread::scope(|scope| {
        let addresses = scope.spawn(|| ip(&["-j", "address", "show"]));
        let ipv4 = scope.spawn(|| ip(&["-j", "-4", "route", "show", "default"]));
        let ipv6 = scope.spawn(|| ip(&["-j", "-6", "route", "show", "default"]));
        let manager = scope.spawn(|| {
            read(
                "/usr/bin/busctl",
                &[
                    "--system",
                    "get-property",
                    "org.freedesktop.NetworkManager",
                    "/org/freedesktop/NetworkManager",
                    "org.freedesktop.NetworkManager",
                    "State",
                ],
            )
        });
        let dns = fs::read_to_string("/etc/resolv.conf").ok().map(|text| {
            text.lines()
                .filter_map(|line| {
                    let mut words = line.split_whitespace();
                    (words.next()? == "nameserver")
                        .then(|| words.next())
                        .flatten()
                })
                .map(str::to_owned)
                .collect::<Vec<_>>()
        });
        let (addresses, addresses_error) = addresses.join().unwrap();
        let (ipv4, ipv4_error) = ipv4.join().unwrap();
        let (ipv6, ipv6_error) = ipv6.join().unwrap();
        let manager = manager.join().unwrap();
        json!({
            "interfaces": addresses,
            "routes4": ipv4,
            "routes6": ipv6,
            "dns": dns,
            "networkManager": match manager.as_deref() {
                Ok("u 70") => "Подключено",
                Ok("u 60") => "Доступна локальная сеть",
                Ok("u 50") => "Доступен локальный канал",
                Ok("u 40") => "Подключение",
                Ok("u 30") => "Отключено",
                Ok("u 20") => "Отключается",
                Ok("u 10") => "Неактивен",
                _ => "Не определено",
            },
            "errors": ([addresses_error, ipv4_error, ipv6_error, manager.err()].into_iter().flatten().collect::<Vec<_>>()),
        })
    })
}

fn ip(args: &[&str]) -> (Value, Option<String>) {
    match read("/usr/sbin/ip", args)
        .and_then(|output| serde_json::from_str(&output).map_err(|err| err.to_string()))
    {
        Ok(value) => (value, None),
        Err(error) => (Value::Null, Some(error)),
    }
}
