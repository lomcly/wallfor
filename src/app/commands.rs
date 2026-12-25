use crate::{browser::tor, diagnostics, storage, workspace};
use serde_json::{Value, json};
use std::path::Path;

pub fn dispatch(request: Value) -> Value {
    let field = |key| request[key].as_str().unwrap_or_default();
    match field("command") {
        "defaults" => json!({"state": workspace::session::default_state()}),
        "load" => {
            result(storage::load(Path::new(field("path"))).map(|state| json!({"state": state})))
        }
        "save" => {
            result(storage::save(Path::new(field("path")), &request["state"]).map(|()| json!({})))
        }
        "audit" => diagnostics::reports::audit(),
        "discoverTor" => json!({"launcher": tor::launcher::discover(
            Path::new(field("data")), Path::new(field("home")), Path::new(field("downloads"))
        )}),
        "tor" => match tor::launcher::validate(field("launcher")) {
            Ok(launcher) => json!({"launcher": launcher}),
            Err(error) => json!({"error": error}),
        },
        _ => json!({"error": "Неизвестная команда"}),
    }
}

fn result(value: std::io::Result<Value>) -> Value {
    value.unwrap_or_else(|error| json!({"error": error.to_string()}))
}
