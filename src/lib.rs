pub mod app;
pub mod browser;
pub mod diagnostics;
pub mod firewall;
pub mod network;
pub mod profiles;
pub mod security;
pub mod storage;
pub mod system;
pub mod workspace;

use std::ffi::{CStr, CString, c_char};

/// Passes a UTF-8 JSON request to the application core.
///
/// # Safety
/// request must point to a readable, NUL-terminated string for the duration of this call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn wallfor_call(request: *const c_char) -> *mut c_char {
    let result = std::panic::catch_unwind(|| {
        if request.is_null() {
            return serde_json::json!({"error": "Пустой запрос"});
        }
        let bytes = unsafe { CStr::from_ptr(request) }.to_bytes();
        match serde_json::from_slice(bytes) {
            Ok(request) => app::commands::dispatch(request),
            Err(error) => serde_json::json!({"error": error.to_string()}),
        }
    })
    .unwrap_or_else(|_| serde_json::json!({"error": "Внутренняя ошибка Wallfor"}));
    CString::new(result.to_string())
        .unwrap_or_default()
        .into_raw()
}

/// Frees a result from wallfor_call.
///
/// # Safety
/// response must be null or a live result from wallfor_call, freed exactly once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn wallfor_free(response: *mut c_char) {
    if !response.is_null() {
        drop(unsafe { CString::from_raw(response) });
    }
}
