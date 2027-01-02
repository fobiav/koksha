# Client architecture

The main rule: **every cross-cutting concern has exactly one mechanism**. A new feature uses the existing mechanisms and does not bring its own.

## Layers

```
lib/features/*  ── screens and state of features
      │  use
lib/core/*      ── actions, settings, errors, the bridge to the core
lib/ui/*        ── theme (tokens) and components
      │
rust/ (core)    ── network, protocol, keys and accounts, local database, encryption, messaging
      │  depends on
koksha-proto    ── protocol types shared with the server
```

Dependencies go only down. A feature does not import another feature; what they share moves to `core/`.

## Where things are

| Folder | The only place where… |
| --- | --- |
| `lib/ui/theme/tokens.dart` | colours, spacing, corner radii and fonts are set (tokens) |
| `lib/ui/theme/themes.dart` | themes (dark, night, light) and `ThemeData` for standard Flutter elements are set |
| `lib/ui/kit/` | components live: buttons, fields, cards, text, icons (`AppIcons`) |
| `lib/ui/kit/app_mark.dart` | the mark of the app is drawn; `flutter test tool/icons_test.dart` makes the icons of Windows, Android and the tray from it |
| `windows/runner/taskbar.cpp` | the taskbar is told to show the icon of the window, not of the shortcut in the Start menu |
| `lib/core/actions/` | actions are described (icon, name, shortcut, handler) |
| `lib/core/settings/` | settings are described (`ChoiceSetting`, `ToggleSetting`…) and stored (`SettingsBackend`: `settings.json` in the data folder, memory in tests; a broken file must never stop the app from starting); the settings screen is built from the registry. A page may hold several sections (tabs or headings), a request for a section opens its page and tab. Hotkeys (`HotkeySetting`) are in groups and are all pressed through `lib/core/calls/hotkeys.dart` |
| `lib/core/language.dart` | the interface language is chosen and stored |
| `lib/core/platform.dart` | the platform is checked (`isDesktop`, `isAndroid`, `isWindows`) |
| `lib/core/notifications/` | notifications are shown and it is decided which message deserves one |
| `lib/core/calls/` | calls live: known and incoming calls, the active call (`activeCallProvider`), handing out the call key, drawing, recording, remote control. Sound, video and screen sharing go only through `CallEngine` (LiveKit in `livekit_engine.dart`) |
| `lib/core/desktop/` | the desktop window, tray, closing to tray and autostart (`--hidden`) live; `WindowShape` is the only place with the sizes of the window: the full one, the compact mode (`compact.dart`, one screen at a time, in the narrow layout of `HomeScreen`) and the small window with a call |
| `lib/core/update/` | the app updates itself: a check at the start and every hour, a silent download, installing only after "Update" (`updateProvider`); on Android the download waits for the person too, the system installer does the rest, and only builds with the permanent signing key update themselves (`KOKSHA_SIGNED`); windows and the bar are in `lib/features/update` |
| `lib/core/windows/` | separate windows (a chat, a stream) live: the list `appWindowsProvider`, the focused window `activeWindowProvider`. Only `native_windows.dart` knows the experimental multi-window API of Flutter |
| `lib/core/log.dart` | the journal `koksha.log`, the only one: two files of 2 MB at most. Addresses of people and servers become `*` in `hidePrivate` before anything is written. The core adds its lines with `journal::add` (`rust/src/journal.rs`), what the person is doing comes from `lib/app/life_journal.dart`, data that could not be read from `JournalObserver`. Never message text, names, keys or tokens |
| `lib/features/reports/` | reports about errors and suggestions: the form that shows what will be sent, the list for the person the server names (`rust/src/client/reports.rs`, spec 03 §3.2.1) |
| `lib/core/errors.dart` | core errors become texts for people (an action gives its own wording through the `api` parameter) |
| `lib/core/secrets/` | tokens and keys are stored (`SecretStore`: the protected storage of the system, memory in tests) |
| `lib/core/messaging/` | the messaging client of the current account is created (`clientProvider`), its changes are listened to (`listenUpdates`), the open chat is kept (`selectedRoomProvider`) |
| `lib/core/format.dart` | time and file sizes are formatted |
| `lib/core/accounts/` | accounts of the device and the current session (`currentSessionProvider`) are kept: adding, switching, logging out; the server offered for sign-up (`preferredServerProvider`) |
| `lib/core/rust/bridge/` | bridge code lives (generated, not edited by hand) |
| `lib/l10n/app_*.arb` | interface texts live, one file per language |
| `lib/features/<feature>/` | a feature lives: `ui/` screens, `state/` state (Riverpod), `data/` calls to the core |
| `lib/app/` | the app is put together: the root of every window (`AppRoot`: theme, localization), separate windows next to the main one (`AppWindowsHost`), sections, shortcuts; the side panel, which folds to a strip of avatars (`shell/sidebar_fold.dart`; what lies in it asks `AppStrip.of` and draws itself without names); `SystemServices` turns on the tray and notifications (only from `main`) |
| `rust/src/api/` | core functions visible from Dart (a thin layer) |
| `rust/src/net/` | HTTP requests, WebSocket and SSH are created, server errors are parsed |
| `rust/src/p2p/` | direct file transfer: a WebRTC connection, STUN, pieces and frames; it knows nothing about accounts (who gives what to whom is in `client/p2p.rs`) |
| `rust/src/update.rs` | a new version is found (`latest.json` of the GitHub release), downloaded, checked (SHA-256) and put in place of the running one by the new version itself (`--apply-update`); `KOKSHA_UPDATE_URL` points it to another release address |
| `windows/installer/` | the Windows installer is described (NSIS, one click, for the current user); it is built in `release.yml` from the same files as the portable archive |
| `rust/src/deploy/` | an own server is installed, updated and backed up: SSH → root or sudo → the script from the crate `koksha-deploy` → the result |
| `rust/src/host/` | the server on this computer runs: the embedded `koksha-server` (`run::start`) with settings from `koksha_deploy::params` |
| `rust/src/crypto/` | cryptography lives: keys from a password (Argon2id + HKDF), the copy of the identity key (XChaCha20-Poly1305), Ed25519 keys, the recovery phrase (BIP-39) |
| `rust/src/account/` | choosing a server, sign-up, login and logout happen (the password never reaches the server); `recovery.rs`: the phrase, the account data copy, the backup server, moving and restoring (spec 09) |
| `rust/src/store/` | the local account database lives (SQLite with migrations); secrets are sealed with the device key |
| `rust/src/e2ee/` | messages are encrypted: vodozemac (Olm between devices, Megolm in rooms), devices are checked against the profile, room keys are backed up |
| `rust/src/client/` | messaging of an account works: the event stream (WebSocket with reconnection), rooms, the timeline, the send queue, contacts, files, calls |
| `rust/src/speech/` | a voice message becomes text and a wave, all on the device: `sound.rs` reads the recording, `model.rs` downloads the model when the person first asks for a text (pinned addresses, sizes and SHA-256), the engine is `rust/tinyasr`, unchanged sources of TinyASR (the published crate is older than its models). Nothing of the recording or the text leaves the device; Dart sees it through `lib/core/speech.dart` |
| `rust/src/error.rs` | the core error type is described |

## Messaging

The interface knows nothing about encryption and network. It reads ready data from the client (`rooms`, `timeline`, `contacts`) and reads it again when a `ClientUpdate` says what has changed.

- A message first goes to the `pending` queue (it is seen at once), then it is encrypted and sent with a `txn_id`. After a reconnection the queue is sent again and the server does not create a duplicate.
- An event that came without its key is kept with its `session_id` and decrypted when the key arrives over Olm or from the key backup.
- What was written before a newcomer (`client/history.rs`, spec 05 §5.3.2) opens only by a signed permission of the one who invited them: over Olm in a group, in the link of a server. With it the device asks the members for the keys; closed messages are not in the timeline, `TimelinePage.closed` tells that some are on their way.
- Mentions (`client/mentions.rs`): the text says "@name", the field `mentions` says who is meant; whether it calls me is decided by my own device when the message arrives. `ComposerHints` offers people and commands over the message field, one list for both.
- A window that is not in front is looked after by `shown_check.dart`: a second after a change of the open chat it makes sure that the change has been read and drawn, and writes to the log what was not.
- The local database is `<data folder>/accounts/<address hash>/<device>.db`. Its encryption key is derived from the device key, which is kept in the protected storage of the system. Logging out deletes the database.
- A voice message is recorded by `voice_recorder.dart`, on a phone while the button is held, on a computer from a press to Send (`composer.dart`). Its text is made when the person asks or, with `showVoiceTextSetting`, when the message is seen; it is kept only in memory.
- What is listened to in chats is in one place, `playbackProvider` (`lib/features/chats/state/playback.dart`): one thing at a time, the next of the same kind after it, in any chat. Messages and the player in the title bar (`AppTitlePlayer`; a bar under the header where the window has no title bar of the app) only show it and press its buttons. Files are played by `SoundTrack` (`core/media/sound_track.dart`), the sound of a video too. Whatever starts to play takes `soundFocusProvider` (`core/media/sound_focus.dart`), which stops the one before it; a recording calls `hush()` and stops all.
- A video message is an attachment named `video_message_*.mp4` (`core/video_recorder.dart`): a plain square clip of 400 px, its corners are round only on the screen. It is written from the camera preview and a microphone, on Windows by the core (`Kind::Message` in `rust/src/record`), on Android by the system (`PhoneRecorder.kt`). `VideoBackend.notes` tells whether the app plays them: Android reads their frames in `rust/src/video/android.rs`, while other clips go to the system player there. `VideoNoteStage` lies over the chat while it is recorded and watched, then the message field sends it as it sends a voice message. It plays through `playbackProvider` as `VideoTrack`; `AppSquareVideo` draws it with the time along the edge. Each place that shows one is a `VideoNotePlace`; the one that plays and is seen in none of them goes on in `VideoNoteCorner` of `AppShell`. Where the app cannot play video it is an ordinary file.

## Calls

- The server gives a LiveKit token and announces the state of the call (`UpdateKind.call`). An incoming call is an ongoing call without any of my devices in it.
- Frames are encrypted with a common call key (LiveKit E2EE). The keeper, the device that joined before all others, makes the key and hands it out: the current one to newcomers, a new one to everyone after somebody leaves (over Olm, spec 07 §7.6). LiveKit does not encrypt AV1 and says nothing about it, so such a codec (`ScreenCodec.sealed` is false) never goes through the call server: it is for direct viewers, and the server gets `ScreenShareOptions.serverCodec`.
- During a call the client sends `ping` every 30 s. In a direct chat it hangs up after 5 minutes alone.
- WebRTC options the plugin does not give are set by the core (`rust/src/trials.rs`): stream frames are shown without waiting, and the echo canceller does not mute people who speak at once at the start of a call. It uses objects of the pinned plugin version, so check it with `KOKSHA_SMOKE_TALK` (`tool/calls_smoke.dart`) after an update.
- Streams are encoded by the video card if it can (`rust/src/encoder`, Windows). The WebRTC of the plugin has only software encoders, so the core finds the tables of its H.264 (OpenH264) and AV1 (libaom) encoders and hands the frames to the encoder of the card through Media Foundation. Each codec has its own failures, and three of them leave it to the processor until the next start. AV1 goes without temporal layers: the card does not know them. If the card refuses or is too slow, the software encoder goes on with the next frame. Nothing outside the core knows about it: the codec "Auto" (`_screenCodecs` in `calls.dart`) means H.264 when there is such a card and VP9 when not. After an update of the plugin run the ignored test in `encoder/table.rs` and `KOKSHA_SMOKE_HIDE` with `KOKSHA_ENCODER=system` (an encoder of the system, for a computer without a card).
- The other side is `rust/src/decoder` (Windows): the WebRTC of the plugin decodes only on the processor, so the core finds the tables of its H.264 (FFmpeg) and VP9 (libvpx) decoders and gives frames larger than 640×360 to the card through Media Foundation. A failure sends the stream back to the usual decoder from the next key frame, three failures switch the card off until the next start; the person can do it with `cardDecodingSetting`. The journal line "receiving …" says what decodes. After an update of the plugin run the ignored test in `decoder/table.rs` and `KOKSHA_SMOKE_HIDE` with `KOKSHA_DECODER=system`.
- A whole screen is captured on the video card too (`rust/src/screen`, Windows): extra frames are not taken, the card makes the picture smaller, draws the cursor and gives ready planes, so a 4K screen costs the processor as much as the stream it becomes. The pictures go into a WebRTC source of the core; `CardScreen` (`card_screen.dart`) makes its track look like any other. If the plugin has to take the sound of the stream, its capture runs beside it once a second. Windows, and screens where the card refuses, are captured by the plugin.
- The sound of a stream (Windows) is captured by the core (`rust/src/sound`, `lib/core/calls/stream_sound.dart`), never with the voices of the call in it. There is no echo cancellation: a program is either taken or left out. First everything but the app is taken at once; if the app is still heard there (a program that repeats all sound, a Windows that does not leave the app out), programs are taken one by one, without the one that repeats it. A recording takes its sound the same way. Where the core cannot, the plugin takes it.
- The sound of a stream begins softly for the viewer (`soft_start.dart`): the first frames may come before the decryption is attached to the track, and that is noise.
- A stream first loses extra frames, then is made smaller to the chosen height, and only then encoded; where the card has not done it, `scaleResolutionDownBy` of the sender does, for every codec. How fast it may be is decided by `streamFlowProvider` (`stream_flow.dart`): viewers tell when the stream does not get through to them (topic `flow`, spec 07 §7.8), and everyone sees on whose side the delay is. The sharer also tells the viewer the numbers of a bad way (they are in the viewer's journal), and a direct way that stays bad is left for the call server until the next stream.
- Past the call server (`lib/core/calls/direct`, spec 07 §7.8) go streams and, in direct chats, voices. Both are the same `DirectStreams`, which decides who connects to whom, over `RtcPeer`, the connection itself. Voices are prepared and switched off (`directVoices` in `direct_choice.dart`): a build for a trial needs `--dart-define=KOKSHA_DIRECT_VOICES=true` on both sides. What has to be solved before they are turned on is in the spec.
- A video nobody can see is neither received nor drawn. A minimised window draws no frames and builds nothing, but its videos would still load the video card, so a view of a video is told about it at once by `WindowSeen` (`core/windows/window_seen.dart`), not by a rebuild. A stream being recorded is kept (`CallEngine.keepScreen`). The own stream is shown 20 times a second in the size of its place, a window captured by the plugin 10 times (`own_screen.dart`); with `ownPreviewSetting` off nothing of it is copied or drawn. While a shared window is minimized, its last picture is sent (`keep_last_picture` in `rust/src/plugin.rs`).
- Who is speaking: on Windows the core listens to the sound itself (`rust/src/voices.rs`), elsewhere the volume comes from WebRTC reports.
- A phone in a call (`android/.../PhoneCall.kt`, `PhoneCamera.kt`): the notification of the call keeps the app alive (`call_service.dart`), the processor and Wi-Fi are kept awake while the screen is off. The lenses of a side are one zoom (`lib/core/calls/phone_camera.dart`). Sharing the screen: the system asks the person, then the notification gets the type `mediaProjection`, only then the capture starts.
- The voice before it goes to a call is processed by the app, `rust/src/mic/whole.rs`: modules, the neural cleaning, modules again. `mic/call.rs` puts it into WebRTC (`call/plugin.rs` on a computer, `call/phone.rs` with `PhoneVoice.kt` on Android), `mic/card` is the sound of the system for "hear myself" (`mic/test.rs`). Gain and filters of WebRTC are off with it, its noise suppression too while the network works; the echo is removed before it.
  - The cleaning is the crate `rust/voice` (it knows nothing about the app; the networks that remove noise and bring back what was lost, with ONNX Runtime next to the program), put into the call by `rust/src/mic/fresh.rs`. The usual processing is this alone: the person chooses a level and may change its parts (`VoiceSwitches`). When the computer or the phone cannot keep up, or the network has not started, noise is left to WebRTC (`micProcessingProvider`) and the page says so; the core measures the network aside and brings it back once there is time for it. What it has learned about a microphone is kept per device (`voiceMemoryProvider`). On a computer it knows when the others sound (`SetRenderPreProcessing`): a quiet voice then is what the echo canceller has left of them, it is hushed and the volume is not learned by it.
  - Legacy (`voiceVersionSetting`, `legacyEffects`) is the processing from before the network, modules alone with the noise suppression of WebRTC. It is a reserve the person can choose on a computer.
  - On a phone (`phoneCleaning`) there is no test and no rack. Noise is left to WebRTC unless the person chooses the network.
  - The own rack (`lib/core/calls/voice_rack.dart`, `lib/features/settings/ui/voice_rack.dart`) works in its place while the official extension `microphone` does (`micTunedProvider`). Modules (`mic/dsp.rs`) go in the order of `micOrderSetting`; the repair of cut tops is always the first, the limiter always the last. Noise, clicks and the volume are one block where each has the new way, the former one or neither, never both. New settings take over by a short crossfade, a running chain is never restarted. A preset is only a set of values of settings, also in a file. Settings of the rack are not in `appSettings`: the rack itself shows them. The first time the rack begins with what the person heard before it (`rackStartProvider`, it also carries over the rack of versions up to 0.1.32).

- The voice from a chosen place (Windows): WebRTC has one channel for a microphone, so `rust/src/stereo.rs` makes a second track with two (`mic/place.rs` puts the voice on its place) and the usual one is silent meanwhile. `lib/core/calls/stereo_voice.dart` is the only file that uses the insides of the media libraries. **Nothing is fed into that track while the microphone is off**: the engine stops it before it turns the microphone off and starts it after. Check with `KOKSHA_SMOKE_EARS`.
- A YouTube clip plays in one page for the whole app (`rust/src/web`, WebView2): it has only the picture and obeys through the player API, the buttons are ours and lie beside it, because a window of the system covers everything of the app. What is open and where it is seen (its message, the corner, full screen) is `lib/features/chats/state/clips.dart`.
- Windows lowers other programs for "communications" devices; the app opens its sound in the usual role (`windows/runner/webrtc_audio.cpp`), so games and music stay as loud.
- A call stands above the messages of its chat, or takes the whole place as in a voice channel (`call_chat.dart`). While the chat is covered, its new messages are not read and are told about.
- The tiles of a call keep their widgets wherever they lie (`GlobalKey` in `call_panel.dart`), so a video never starts anew, and fly to a new place (`AppFlight`) when the arrangement changes; when only the size of the stage does, they follow at once. Where a dragged tile goes is counted from the places of the grid, which stand still. Who watches whose stream is `streamViewersProvider`; everything else about viewers asks it.
- While a call goes on the screen stays on (`screen_awake.dart`): Windows is asked by the core, Linux and Android by their runners. On Android 12 and later the screen still turns off at the ear while the voice comes from the earpiece (`PhoneScreen.kt`).
- Windows of the system (the command line, the registry, the task manager, combinations with Win: `rust/src/input/system.rs`) take no input of the controller until the owner opens one or all, at the longest until the end of control. Only the core decides, on both ways of the input; an answer is about exactly the window that was refused. It is a guard, not a wall: what is started from a folder still starts.
- Drawings of viewers for OBS (`rust/src/page`, `drawings_page.dart`): a transparent page served on 127.0.0.1 by a secret link while an extension with the right `drawings.local` works. `BoardFeed` draws the changed parts both for it and for the window over the screen (`rust/src/overlay`). The extension itself gets neither the drawings nor the link.
- Remote control (`rust/src/input/`) types and clicks with `SendInput`, as a mouse and a keyboard would. The input goes from core to core over a connection of its own (`line.rs`), past the interface; without a direct way, as messages of the call. The controller sees one cursor, the one of the other computer. The own one instead of it, how it looks, how the picture is sent meanwhile and the numbers of the delay are `lib/core/calls/control_tuning.dart`: only an extension with the right `control` turns these knobs, the app itself has no settings for them.

## Emoji

Emoji look the same everywhere: `NotoColorEmoji.ttf` is the fallback of every font (`emojiFont`), and `tool/fonts_without_emoji.py` takes the few emoji out of the other fonts. A message of emoji alone moves (`assets/emoji/animated`, made by `tool/gen_moving_emoji.py`), as stickers do, whatever the system says about animations.

## The feel

`lib/core/feel` and `lib/ui/kit/feel` draw what `app.feel` of an extension describes: letters out of the message field, shaking, fire. Sounds are made by the synthesizer of the core (`rust/src/synth`), there are no sound files. An extension only describes; typed text never goes to it.

## Extensions

- An extension is one JavaScript file. It runs in QuickJS compiled to WebAssembly (`rust/ext_vm`, built by `tool/build_ext_vm.sh` into `rust/src/ext/vm.wasm`) inside the `wasmi` interpreter, with limits on time and memory. There are no files, network, clock tricks or processes inside; the only way out is `rust/src/ext/door.rs`, which checks every request against the rights the person has allowed.
- `rust/extensions` are the official ones, a part of the app. `docs/EXTENSIONS.md` is the guide for authors, it is also saved from the settings page; a change in the interface of extensions changes the guide, and its example is run by a test. The interface of `"api": 1` is a promise to the files people already have: names, events and keys are only added, and one that is replaced goes on working by means of the new one (as `app.mode` by the switch of the app). `nothing_of_the_first_interface_goes_away` in `rust/src/ext/tests.rs` holds the list.
- One copy runs for the app and one for each chat (`worker.rs`); copies cannot talk to each other, so a chat cannot leak into another one.
- `registry.rs` holds the list, the choices of the person and the consent. Consent is the text of the rights: other rights ask again. No request of `door.rs` can change it, and while the consent window is open nothing of any extension is drawn (`ExtensionsState.asking`).
- `net.rs` is the only network: https, hosts named in the header, public addresses only.
- The catalogue (`rust/src/client/catalogue.rs`, server spec 03 §3.13): the server is not trusted. A file is taken only with the signature of its owner or of a helper from a list the owner has signed; the owner's key is remembered at the first installation. An update is installed only by a press, and other rights ask again.
- The interface: `lib/core/extensions` (state), `lib/features/extensions` (settings page, windows, effects, consent). Windows are trees of plain nodes drawn by `ExtensionView` from the kit; an extension never gets a canvas over the app or its input events. A look may also bring a decoration (`lib/ui/theme/decor.dart`): a scene behind the window (`AppScene`), lines around places (`AppFrame`), a font of titles. It is a part of the tokens like colours, so the widgets have no case for an extension. `app.panel` (a line or a card above the chats) is described the same way, and the switch of an extension in the title bar by `switch` in its header.

## Own server

The section **Own server** (`features/servers`) and the button on the first screen. The wizard asks for the address, login and a password or key, shows the fingerprint of the server key for confirmation, then the settings, then the progress by steps. There is one task for the whole app (`deployJobProvider`). The core stream ends with `done` or `failed`. The list (`myServersProvider`, in `SecretStore`) keeps the login address, the fingerprint and the result; the SSH password and key are asked for before every task and never saved.

## Moving and recovery

Everything is in `rust/src/account/recovery.rs`. The password and the phrase never reach the server: it gets only derived values and encrypted copies of the key.

- The account data copy (contacts, blocks, rooms with members) is encrypted with a key derived from the identity key. It lies on the home server and goes to the backup server from there.
- Moving and restoring register a new address with the same identity key, sign a `MoveRecord` and send it to the addresses from the data copy.
- The error `gone` carries the new address in `CoreError.movedTo`.
- Only `accountBackupProvider` updates the data copy in the background.

## The window

- On Windows the frame is ours. `rust/src/frame` takes the system frame off, tells the system where the title bar and the edges are (so the system itself moves, resizes and maximises the window from the first pixel) and on Windows 10 draws the shadow. What the title bar looks like is `AppTitleBar` and `lib/app/window_frame.dart`; its parts report their places through `dragArea`. A window is never moved by our own code.
- Whether the person is looking at the app is `appActiveProvider` (`lib/core/app_active.dart`). Windows tells the state only when it changes, so until then the window itself is asked. On Windows notifications are small windows of our own by default (`popupWindowProvider`); those of the system are a choice in the settings. What is hidden in them and from whom is decided in one place (`lib/core/notifications/veil.dart`): our own cards draw dust over the hidden part, the system is not told it at all. While the whole screen is shared, the window of the notifications is not captured, and right under it lies a second one for the viewers, all in dust.
- A menu stays up to date while it is open: it is built from providers, not from a list made at the press.
- A part with a menu of its own is an `AppMenuArea` (the right button, a long press). Areas may lie in one another: only the innermost one opens its menu.

## Look rules (checked automatically)

Not allowed outside `lib/ui/`: `Color(…)`, `Colors.…`, `TextStyle(…)`, standard Flutter buttons and fields, `Icons.…`, numeric corner radii and interface texts as strings in `Text('…')`. The check is `tool/design_rules.dart`; the test `test/design_rules_test.dart` and CI run it. If a component or a token is missing, add it to `lib/ui/` (and to the showcase, `features/showcase`).

Everywhere, the components included, sizes come from one scale (`AppTokens`), and the same check watches it:

- Gaps are 2, 4, 8, 12, 16, 24 or 32 (`space`). Corners are 6 for check boxes and hints, 8 for what is pressed, 12 for what holds other things, 16 for bubbles (`radii`); a thing with an inset inside a rounded one takes `radii.inside`. Icons are 16 beside text, 20 in buttons, 24 in the call and on a phone, 48 where a picture is missing. Heights are in `sizes`.
- Cards, menus and windows differ from what is under them by colour (`AppLayer`), without lines. The only shadow is `lift` / `shadow`. Neighbouring panels have one line between them.
- Things are centred by layout only. A picture or a text that looks off is never moved by a few pixels: its box is wrong.
- Buttons side by side have one width: `AppButtons`.
- A row that lights up keeps its text in line with the text around it, its light goes into the padding: `AppRows`.
- A place that really needs another number says why: `// scale: reason`.

What the components take care of, so screens do not have to:

- Only what can be pressed is lit under the pointer, over its whole area; everything acts on release.
- A hint is under its element (inside a message above it: the reaction hangs below); a gap between neighbours is at least 4.
- Lines and pictures are on whole pixels at any system scale (`AppLine`).
- What is hidden (a spoiler, a private notification) is dust (`AppDust`), never a blur: the hidden is not drawn under it.
- On and off must be told apart at a glance in every theme: on is filled with `onAccentStrong`, off is empty and grey.

So every new button is an `AppButton`: it takes colours from tokens and follows the theme and the theme editor by itself.

## How to add a feature

1. Protocol: types and events in `koksha_server/crates/proto` and `docs/spec`.
2. Core: the logic in `rust/src/<area>/`, a thin function in `rust/src/api/`, then `flutter_rust_bridge_codegen generate`.
3. `lib/features/<feature>/data/`: a wrapper over the bridge (screens do not call the bridge).
4. `lib/features/<feature>/state/`: state (a Riverpod `Notifier`).
5. `lib/features/<feature>/ui/`: screens built only from `ui/kit`.
6. Texts: `lib/l10n/app_en.arb` and all other languages.
7. Actions: an `AppAction` and a line in the registry. Settings: an entry in `settings_registry.dart`.
8. Tests: Dart in `test/`, Rust next to the code; scenarios against a real server in `rust/tests/` (the server runs in the same process).
