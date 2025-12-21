use slh_bench_core::run_bench;
use std::ffi::{c_char, CString};

#[unsafe(no_mangle)]
pub extern "C" fn slh_bench_run() -> *mut c_char {
    let output = run_bench();
    CString::new(output).unwrap_or_else(|_| CString::new("invalid output").unwrap()).into_raw()
}

#[unsafe(no_mangle)]
pub extern "C" fn slh_bench_free(ptr: *mut c_char) {
    if ptr.is_null() {
        return;
    }
    unsafe {
        let _ = CString::from_raw(ptr);
    }
}

#[cfg(target_os = "android")]
mod android {
    use super::run_bench;
    use jni::objects::JClass;
    use jni::sys::jstring;
    use jni::JNIEnv;

    #[unsafe(no_mangle)]
    pub extern "C" fn Java_com_slh_1bench_1rn_RustBench_runBench(
        env: JNIEnv,
        _class: JClass,
    ) -> jstring {
        match env.new_string(run_bench()) {
            Ok(output) => output.into_raw(),
            Err(_) => std::ptr::null_mut(),
        }
    }
}
