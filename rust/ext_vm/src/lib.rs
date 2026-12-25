//! The JavaScript engine of extensions. It is compiled to WebAssembly and runs inside an
//! interpreter: an error in the engine itself stays inside its own memory. The only ways out are
//! the two functions below, and both carry JSON text.

use std::cell::RefCell;

use rquickjs::{CatchResultExt, Context, Ctx, Function, Runtime, qjs};

#[link(wasm_import_module = "koksha")]
unsafe extern "C" {
    /// A request to the app; returns the length of the answer.
    fn call(ptr: *const u8, len: usize) -> usize;
    /// Copies the answer of the last request.
    fn answer(to: *mut u8);
}

thread_local! {
    static VM: RefCell<Option<(Runtime, Context)>> = const { RefCell::new(None) };
}

fn ask(request: String) -> String {
    let len = unsafe { call(request.as_ptr(), request.len()) };
    let mut out = vec![0u8; len];
    unsafe { answer(out.as_mut_ptr()) };
    String::from_utf8(out).unwrap_or_default()
}

fn tell_error(text: &str) {
    // `{text:?}` is not JSON for all characters, so the engine is not asked for help here.
    let escaped: String = text
        .chars()
        .flat_map(|c| match c {
            '"' | '\\' => vec!['\\', c],
            '\n' => vec!['\\', 'n'],
            c if c < ' ' => vec![' '],
            c => vec![c],
        })
        .collect();
    ask(format!(r#"{{"op":"error","text":"{escaped}"}}"#));
}

/// Memory for text coming from the app.
#[unsafe(no_mangle)]
pub extern "C" fn room(len: usize) -> *mut u8 {
    Box::leak(vec![0u8; len].into_boxed_slice()).as_mut_ptr()
}

fn taken(ptr: *mut u8, len: usize) -> Vec<u8> {
    unsafe { Box::from_raw(std::ptr::slice_from_raw_parts_mut(ptr, len)) }.into_vec()
}

/// Continues what waits in promises.
fn run_jobs(cx: &Ctx) {
    let mut of = std::ptr::null_mut();
    // SAFETY: the runtime is alive as long as its context.
    unsafe {
        let rt = qjs::JS_GetRuntime(cx.as_raw().as_ptr());
        while qjs::JS_ExecutePendingJob(rt, &mut of) != 0 {}
    }
}

/// Runs a script: first the library, then the extension. 1 is an error (told to the app).
#[unsafe(no_mangle)]
pub extern "C" fn load(ptr: *mut u8, len: usize) -> i32 {
    let source = taken(ptr, len);
    VM.with_borrow_mut(|vm| {
        if vm.is_none() {
            let rt = Runtime::new().expect("runtime");
            rt.set_max_stack_size(256 * 1024);
            let cx = Context::full(&rt).expect("context");
            cx.with(|cx| {
                let f = Function::new(cx.clone(), ask).expect("function");
                cx.globals().set("__ask", f).expect("global");
            });
            *vm = Some((rt, cx));
        }
        let (_, cx) = vm.as_ref().expect("created");
        let ok = cx.with(|cx| match cx.eval::<(), _>(source).catch(&cx) {
            Ok(()) => true,
            Err(e) => {
                tell_error(&e.to_string());
                false
            }
        });
        cx.with(|cx| run_jobs(&cx));
        i32::from(!ok)
    })
}

/// Something happened: JSON goes to the `__event` function of the library.
#[unsafe(no_mangle)]
pub extern "C" fn event(ptr: *mut u8, len: usize) {
    let text = String::from_utf8(taken(ptr, len)).unwrap_or_default();
    VM.with_borrow(|vm| {
        let Some((_, cx)) = vm else { return };
        cx.with(|cx| {
            let done = cx
                .globals()
                .get::<_, Function>("__event")
                .and_then(|f| f.call::<_, ()>((text,)));
            if let Err(e) = done.catch(&cx) {
                tell_error(&e.to_string());
            }
            run_jobs(&cx);
        });
    });
}
