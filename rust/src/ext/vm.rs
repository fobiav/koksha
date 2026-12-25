//! One running copy of an extension: the JavaScript engine compiled to WebAssembly, inside an
//! interpreter written in safe Rust. The script cannot reach anything except the function `ask` it is
//! given; an endless loop or a script that eats memory is stopped and only this copy ends.

use std::sync::OnceLock;
use std::time::{Duration, Instant};

use serde_json::Value;
use wasmi::{
    Caller, Config, Engine, Extern, Instance, Linker, Memory, Module, Store, StoreLimits,
    StoreLimitsBuilder, TypedFunc, TypedResumableCall, WasmResults,
};

/// Built by `tool/build_ext_vm.sh`.
static ENGINE_CODE: &[u8] = include_bytes!("vm.wasm");

/// Memory of one copy.
const MEMORY: usize = 24 << 20;

/// How long a script may calculate at one event.
const TIME: Duration = Duration::from_millis(1500);

/// The clock is looked at after each such portion of work (10-20 ms on a computer).
const FUEL: u64 = 400_000_000;

/// A portion takes no longer than this even on a slow phone: more means that the device was asleep.
const PORTION_MAX: Duration = Duration::from_millis(250);

/// The longest text that goes in or out at once.
pub const TEXT_MAX: usize = 4 << 20;

/// Answers a request of the script.
pub type Ask = Box<dyn FnMut(Value) -> Value + Send>;

struct State {
    limits: StoreLimits,
    ask: Ask,
    answer: Vec<u8>,
}

/// The copy has been stopped: by its limits or by an error of the engine.
#[derive(Debug)]
pub struct Stopped(pub String);

pub struct Vm {
    store: Store<State>,
    memory: Memory,
    room: TypedFunc<u32, u32>,
    load: TypedFunc<(u32, u32), u32>,
    event: TypedFunc<(u32, u32), ()>,
}

fn module() -> &'static (Engine, Module) {
    static MODULE: OnceLock<(Engine, Module)> = OnceLock::new();
    MODULE.get_or_init(|| {
        let mut config = Config::default();
        config.consume_fuel(true);
        let engine = Engine::new(&config);
        let module = Module::new(&engine, ENGINE_CODE).expect("the engine is a part of the app");
        (engine, module)
    })
}

fn memory(caller: &Caller<'_, State>) -> Result<Memory, wasmi::Error> {
    caller
        .get_export("memory")
        .and_then(Extern::into_memory)
        .ok_or_else(|| wasmi::Error::new("no memory"))
}

fn call(mut caller: Caller<'_, State>, ptr: u32, len: u32) -> Result<u32, wasmi::Error> {
    if len as usize > TEXT_MAX {
        return Err(wasmi::Error::new("the request is too long"));
    }
    let mut text = vec![0; len as usize];
    memory(&caller)?.read(&caller, ptr as usize, &mut text)?;
    let request = serde_json::from_slice(&text).unwrap_or(Value::Null);
    let state = caller.data_mut();
    state.answer = (state.ask)(request).to_string().into_bytes();
    Ok(state.answer.len() as u32)
}

fn answer(mut caller: Caller<'_, State>, to: u32) -> Result<(), wasmi::Error> {
    let text = std::mem::take(&mut caller.data_mut().answer);
    Ok(memory(&caller)?.write(&mut caller, to as usize, &text)?)
}

/// The C library inside expects a system around it. There is none: no files, no environment, only a
/// clock and random numbers.
fn system(linker: &mut Linker<State>) -> Result<(), wasmi::Error> {
    const WASI: &str = "wasi_snapshot_preview1";
    const NOT_THERE: u32 = 8;
    linker
        .func_wrap(
            WASI,
            "clock_time_get",
            |mut c: Caller<'_, State>, _: u32, _: u64, out: u32| -> Result<u32, wasmi::Error> {
                // To a millisecond: an exact clock helps to spy on the processor.
                let ns = crate::store::now_ms().unsigned_abs() * 1_000_000;
                memory(&c)?.write(&mut c, out as usize, &ns.to_le_bytes())?;
                Ok(0)
            },
        )?
        .func_wrap(
            WASI,
            "random_get",
            |mut c: Caller<'_, State>, out: u32, len: u32| -> Result<u32, wasmi::Error> {
                let mut bytes = vec![0; (len as usize).min(1024)];
                getrandom::fill(&mut bytes).map_err(|e| wasmi::Error::new(e.to_string()))?;
                memory(&c)?.write(&mut c, out as usize, &bytes)?;
                Ok(0)
            },
        )?
        .func_wrap(
            WASI,
            "environ_sizes_get",
            |mut c: Caller<'_, State>, a: u32, b: u32| -> Result<u32, wasmi::Error> {
                let m = memory(&c)?;
                m.write(&mut c, a as usize, &[0; 4])?;
                m.write(&mut c, b as usize, &[0; 4])?;
                Ok(0)
            },
        )?
        .func_wrap(WASI, "environ_get", |_: u32, _: u32| 0u32)?
        .func_wrap(WASI, "fd_close", |_: u32| NOT_THERE)?
        .func_wrap(WASI, "fd_fdstat_get", |_: u32, _: u32| NOT_THERE)?
        .func_wrap(WASI, "fd_seek", |_: u32, _: u64, _: u32, _: u32| NOT_THERE)?
        .func_wrap(WASI, "fd_write", |_: u32, _: u32, _: u32, _: u32| NOT_THERE)?
        .func_wrap(WASI, "proc_exit", |code: u32| -> Result<(), wasmi::Error> {
            Err(wasmi::Error::i32_exit(code.cast_signed()))
        })?;
    Ok(())
}

/// Calls the engine and stops it when the time is over. Fuel alone does not measure time: an empty
/// loop of a script and a sort of a large array spend it at very different speeds.
fn run<T, R: WasmResults>(
    store: &mut Store<T>,
    f: TypedFunc<(u32, u32), R>,
    at: (u32, u32),
) -> Result<R, wasmi::Error> {
    let mut spent = Duration::ZERO;
    let mut since = Instant::now();
    let mut call = f.call_resumable(&mut *store, at)?;
    loop {
        match call {
            TypedResumableCall::Finished(r) => return Ok(r),
            TypedResumableCall::HostTrap(t) => {
                return Err(wasmi::Error::new(t.host_error().to_string()));
            }
            TypedResumableCall::OutOfFuel(rest) => {
                spent += since.elapsed().min(PORTION_MAX);
                if spent > TIME {
                    return Err(wasmi::Error::new("out of fuel"));
                }
                store.set_fuel(FUEL.max(rest.required_fuel()))?;
                since = Instant::now();
                call = rest.resume(&mut *store)?;
            }
        }
    }
}

fn stopped(e: wasmi::Error) -> Stopped {
    let text = e.to_string();
    Stopped(if text.contains("fuel") {
        "the extension calculates for too long".into()
    } else if text.contains("unreachable") {
        "the extension ran out of memory".into()
    } else {
        text
    })
}

impl Vm {
    /// A new copy without any script yet.
    pub fn new(ask: Ask) -> Result<Self, Stopped> {
        Self::build(ask).map_err(stopped)
    }

    fn build(ask: Ask) -> Result<Self, wasmi::Error> {
        let (engine, module) = module();
        let limits = StoreLimitsBuilder::new()
            .memory_size(MEMORY)
            .instances(1)
            .memories(1)
            .tables(4)
            .build();
        let mut store = Store::new(
            engine,
            State {
                limits,
                ask,
                answer: Vec::new(),
            },
        );
        store.limiter(|s| &mut s.limits);
        store.set_fuel(FUEL)?;
        let mut linker = Linker::new(engine);
        linker
            .func_wrap("koksha", "call", call)?
            .func_wrap("koksha", "answer", answer)?;
        system(&mut linker)?;
        let instance: Instance = linker.instantiate_and_start(&mut store, module)?;
        instance
            .get_typed_func::<(), ()>(&store, "_initialize")?
            .call(&mut store, ())?;
        Ok(Self {
            memory: instance
                .get_memory(&store, "memory")
                .ok_or_else(|| wasmi::Error::new("no memory"))?,
            room: instance.get_typed_func(&store, "room")?,
            load: instance.get_typed_func(&store, "load")?,
            event: instance.get_typed_func(&store, "event")?,
            store,
        })
    }

    fn put(&mut self, text: &str) -> Result<(u32, u32), wasmi::Error> {
        self.store.set_fuel(FUEL)?;
        let len = u32::try_from(text.len()).map_err(|_| wasmi::Error::new("too long"))?;
        let ptr = self.room.call(&mut self.store, len)?;
        self.memory
            .write(&mut self.store, ptr as usize, text.as_bytes())?;
        Ok((ptr, len))
    }

    /// Runs a script; `false` is an error in it (it has been told through `ask`).
    pub fn load(&mut self, source: &str) -> Result<bool, Stopped> {
        self.put(source)
            .and_then(|at| run(&mut self.store, self.load, at))
            .map(|code| code == 0)
            .map_err(stopped)
    }

    /// Tells the script about an event.
    pub fn event(&mut self, event: &Value) -> Result<(), Stopped> {
        self.put(&event.to_string())
            .and_then(|at| run(&mut self.store, self.event, at))
            .map_err(stopped)
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{Arc, Mutex};

    use serde_json::json;

    use super::*;

    fn vm() -> (Vm, Arc<Mutex<Vec<Value>>>) {
        let heard = Arc::new(Mutex::new(Vec::new()));
        let h = heard.clone();
        let vm = Vm::new(Box::new(move |v| {
            h.lock().expect("heard").push(v);
            json!({ "ok": 7 })
        }))
        .expect("starts");
        (vm, heard)
    }

    #[test]
    fn a_script_asks_and_hears_events() {
        let (mut vm, heard) = vm();
        assert!(
            vm.load(
                "globalThis.__event = async (e) => { const a = JSON.parse(__ask('{\"op\":\"x\"}'));
                 await null; __ask(JSON.stringify({ got: JSON.parse(e).n + a.ok })); }"
            )
            .expect("runs")
        );
        vm.event(&json!({ "n": 1, "text": "ёлка 🎄" }))
            .expect("event");
        assert_eq!(
            *heard.lock().expect("heard"),
            [json!({ "op": "x" }), json!({ "got": 8 })]
        );
    }

    #[test]
    fn nothing_of_the_system_is_there() {
        let (mut vm, heard) = vm();
        vm.load(
            "__ask(JSON.stringify(['fetch', 'require', 'process', 'std', 'os', 'XMLHttpRequest',
             'WebSocket', 'WebAssembly'].filter((n) => n in globalThis)))",
        )
        .expect("runs");
        assert_eq!(*heard.lock().expect("heard"), [json!([])]);
    }

    #[test]
    fn endless_loops_memory_and_recursion_are_stopped() {
        let (mut a, _) = vm();
        assert!(a.load("for (;;) {}").is_err());
        let (mut b, heard) = vm();
        // Memory: an error of the script or the end of the copy, not of the app.
        let _ = b.load("const a = []; for (;;) a.push('x'.repeat(1e6) + a.length);");
        assert!(heard.lock().expect("heard").len() <= 1);
        let (mut c, heard) = vm();
        let _ = c.load("(function f() { f(); })()");
        assert!(heard.lock().expect("heard").len() <= 1);
    }

    #[test]
    fn an_error_is_told() {
        let (mut vm, heard) = vm();
        assert!(!vm.load("throw new Error('oh \"no\"')").expect("runs"));
        let text = heard.lock().expect("heard")[0]["text"].to_string();
        assert!(text.contains("oh"), "{text}");
    }

    #[test]
    fn there_is_time_for_real_work() {
        let (mut vm, _) = vm();
        assert!(
            vm.load("let n = 0; for (let i = 0; i < 100000; i++) n += i;")
                .expect("finishes")
        );
    }
}
