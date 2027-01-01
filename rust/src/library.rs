//! Libraries of the system that may be missing: then there is no sound, but the app starts.

/// Functions of a library.
macro_rules! library {
    ($name:ident, $file:literal, { $($field:ident = $symbol:literal: $kind:ty,)* }) => {
        pub(crate) struct $name { $(pub(crate) $field: $kind,)* }

        impl $name {
            pub(crate) fn load() -> Option<Self> {
                use std::ffi::c_void;
                // SAFETY: the names are C strings; the library stays loaded for good.
                let lib = unsafe { libc::dlopen($file.as_ptr(), libc::RTLD_NOW) };
                if lib.is_null() {
                    return None;
                }
                Some(Self { $($field: {
                    // SAFETY: as above.
                    let f = unsafe { libc::dlsym(lib, $symbol.as_ptr()) };
                    if f.is_null() {
                        return None;
                    }
                    // SAFETY: the type is the one from the header of the library.
                    unsafe { std::mem::transmute::<*mut c_void, $kind>(f) }
                },)* })
            }
        }
    };
}

pub(crate) use library;
