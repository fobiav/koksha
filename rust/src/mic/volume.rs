//! System volume of microphones during a call: nobody but a person can move it. When a person
//! changes it in the sound settings window, the new value is held.

use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use windows::Win32::Foundation::CloseHandle;
use windows::Win32::Media::Audio::Endpoints::IAudioEndpointVolume;
use windows::Win32::Media::Audio::{
    DEVICE_STATE_ACTIVE, IMMDeviceEnumerator, MMDeviceEnumerator, eCapture,
};
use windows::Win32::System::Com::{
    CLSCTX_ALL, COINIT_MULTITHREADED, CoCreateInstance, CoInitializeEx, CoTaskMemFree,
};
use windows::Win32::System::SystemInformation::GetTickCount;
use windows::Win32::System::Threading::{
    OpenProcess, PROCESS_NAME_WIN32, PROCESS_QUERY_LIMITED_INFORMATION, QueryFullProcessImageNameW,
};
use windows::Win32::UI::Input::KeyboardAndMouse::{GetLastInputInfo, LASTINPUTINFO};
use windows::Win32::UI::WindowsAndMessaging::{GetForegroundWindow, GetWindowThreadProcessId};
use windows::core::{PWSTR, Result};

const TICK: Duration = Duration::from_millis(200);
/// Every this many checks look for new microphones (5 s).
const RESCAN: u32 = 25;

/// Windows in which a person changes the microphone volume.
const SETTINGS_APPS: [&str; 19] = [
    "systemsettings.exe",
    "applicationframehost.exe",
    "rundll32.exe",
    "sndvol.exe",
    "explorer.exe",
    "shellexperiencehost.exe",
    "shellhost.exe",
    "controlcenter.exe",
    "eartrumpet.exe",
    "lghub.exe",
    "steelseriesgg.exe",
    "rtkuwp.exe",
    "rtkauduservice64.exe",
    "nvidia broadcast.exe",
    "voicemeeter.exe",
    "voicemeeterpro.exe",
    "voicemeeter8.exe",
    "voicemeeter8x64.exe",
    "razer synapse 3.exe",
];

static HOLD: Mutex<Option<Arc<AtomicBool>>> = Mutex::new(None);

pub fn hold(on: bool) {
    let mut guard = HOLD.lock().unwrap_or_else(|e| e.into_inner());
    if on == guard.is_some() {
        return;
    }
    if let Some(stop) = guard.take() {
        stop.store(true, Ordering::Relaxed);
        return;
    }
    let stop = Arc::new(AtomicBool::new(false));
    let flag = stop.clone();
    let started = std::thread::Builder::new()
        .name("mic-volume".into())
        .spawn(move || {
            let _ = run(&flag);
        })
        .is_ok();
    *guard = started.then_some(stop);
}

struct Held {
    volume: IAudioEndpointVolume,
    level: f32,
}

fn run(stop: &AtomicBool) -> Result<()> {
    // SAFETY: ordinary Core Audio calls; the objects live inside this thread.
    unsafe {
        let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
        let all: IMMDeviceEnumerator = CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL)?;
        let mut mics: HashMap<String, Held> = HashMap::new();
        let mut tick = 0u32;
        while !stop.load(Ordering::Relaxed) {
            if tick.is_multiple_of(RESCAN) {
                let list = all.EnumAudioEndpoints(eCapture, DEVICE_STATE_ACTIVE)?;
                let mut seen = Vec::new();
                for i in 0..list.GetCount()? {
                    let device = list.Item(i)?;
                    let raw = device.GetId()?;
                    let id = raw.to_string().unwrap_or_default();
                    CoTaskMemFree(Some(raw.0.cast()));
                    seen.push(id.clone());
                    if mics.contains_key(&id) {
                        continue;
                    }
                    if let Ok(volume) = device.Activate::<IAudioEndpointVolume>(CLSCTX_ALL, None)
                        && let Ok(level) = volume.GetMasterVolumeLevelScalar()
                    {
                        mics.insert(id, Held { volume, level });
                    }
                }
                mics.retain(|id, _| seen.contains(id));
            }
            for m in mics.values_mut() {
                let Ok(now) = m.volume.GetMasterVolumeLevelScalar() else {
                    continue;
                };
                if (now - m.level).abs() < 0.005 {
                    continue;
                }
                if adjusted_by_person() {
                    m.level = now;
                } else {
                    let _ = m
                        .volume
                        .SetMasterVolumeLevelScalar(m.level, std::ptr::null());
                }
            }
            tick = tick.wrapping_add(1);
            std::thread::sleep(TICK);
        }
    }
    Ok(())
}

/// The sound settings window is open and the person has just touched the mouse or keys.
fn adjusted_by_person() -> bool {
    // SAFETY: only asks the system; the path buffer is ours.
    unsafe {
        let mut last = LASTINPUTINFO {
            cbSize: size_of::<LASTINPUTINFO>() as u32,
            dwTime: 0,
        };
        if !GetLastInputInfo(&mut last).as_bool()
            || GetTickCount().wrapping_sub(last.dwTime) > 2_000
        {
            return false;
        }
        let mut pid = 0;
        GetWindowThreadProcessId(GetForegroundWindow(), Some(&mut pid));
        let Ok(process) = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid) else {
            return false;
        };
        let mut path = [0u16; 1024];
        let mut len = path.len() as u32;
        let got = QueryFullProcessImageNameW(
            process,
            PROCESS_NAME_WIN32,
            PWSTR(path.as_mut_ptr()),
            &mut len,
        );
        let _ = CloseHandle(process);
        if got.is_err() {
            return false;
        }
        let path = String::from_utf16_lossy(&path[..len as usize]).to_lowercase();
        let exe = path.rsplit('\\').next().unwrap_or_default();
        SETTINGS_APPS.contains(&exe)
    }
}
