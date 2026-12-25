pub mod settings;
#[cfg(unix)]
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};

use crate::workspace::session::{State, default_state};
use serde_json::Value;
use std::{
    fs::{self, OpenOptions},
    io::{self, Write},

    path::Path,
};

pub fn load(path: &Path) -> io::Result<State> {
    match fs::read(path) {
        Ok(bytes) => {
            let mut state: State = serde_json::from_slice(&bytes)?;
            state.prepare_for_storage().map_err(io::Error::other)?;
            Ok(state)
        }
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(default_state()),
        Err(error) => Err(error),
    }
}

pub fn save(path: &Path, value: &Value) -> io::Result<()> {
    let mut state: State = serde_json::from_value(value.clone())?;
    state.prepare_for_storage().map_err(io::Error::other)?;
    let parent = path
        .parent()
        .ok_or_else(|| io::Error::other("Некорректный путь сессии"))?;
    let mut directory = fs::DirBuilder::new();
    #[cfg(unix)]
    directory.mode(0o700);
    directory.recursive(true).create(parent)?;
    let temporary = path.with_extension(format!("{}.tmp", std::process::id()));
    let mut options = OpenOptions::new();
    #[cfg(unix)]
    options.mode(0o600);
    let mut output = options.write(true).create_new(true).open(&temporary)?;
    let result = (|| {
        serde_json::to_writer(&mut output, &state)?;
        output.write_all(b"\n")?;
        output.sync_all()?;
        drop(output);
        fs::rename(&temporary, path)?;
        #[cfg(unix)]
        fs::File::open(parent)?.sync_all()?;
        Ok(())
    })();
    if result.is_err() {
        let _ = fs::remove_file(temporary);
    }
    result
}
