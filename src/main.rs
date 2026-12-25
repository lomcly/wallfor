use serde_json::{Value, json};

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let request: Value = match std::env::args().nth(1).as_deref() {
        Some("audit") => json!({"command": "audit"}),
        Some("defaults") => json!({"command": "defaults"}),
        Some("request") => serde_json::from_reader(std::io::stdin().lock())?,
        _ => {
            eprintln!("Usage: wallfor-core audit | defaults | request");
            std::process::exit(2);
        }
    };
    let response = wallfor::app::commands::dispatch(request);
    println!("{}", serde_json::to_string_pretty(&response)?);
    if response.get("error").is_some() {
        std::process::exit(1);
    }
    Ok(())
}
