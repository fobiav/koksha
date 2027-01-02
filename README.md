# Koksha

A free messenger with federation. Your account lives on a server you choose, or on your own one, and you can talk to people on any other server.

[Русский](docs/README.ru.md)

- **Chats.** Private and group chats with end-to-end encryption, replies, reactions, stickers, files, scheduled and disappearing messages, secret chats.
- **Servers with channels.** Text and voice channels for communities.
- **Calls.** Voice, video and screen sharing with sound, drawing on the shared screen, a whiteboard, recording and remote control.
- **Extensions.** Change the look and behaviour, add commands and windows. Each runs in a closed box and does only what you allow. [The guide](docs/EXTENSIONS.md) can be given to Claude to make your own.
- **Your own server in a few clicks.** The app installs it on a VPS over SSH or runs it on your computer.
- **No lock-in.** An account can be moved to another server. A backup server keeps a copy in case the home one disappears.

Everything is encrypted on your device: servers do not see messages, files or calls.

## Download

Get the latest version on the [releases page](https://github.com/fobiav/koksha/releases).

| System | File |
| --- | --- |
| Windows 10 and 11 | `koksha-windows-x64-setup.exe`: the installer, no administrator rights needed. Without installing: `koksha-windows-x64-portable.zip`, unpack it and run `koksha.exe` |
| Android | `koksha-android-arm64-v8a.apk` for most phones |
| Linux | `koksha-linux-x64.tar.gz`: unpack it and run `koksha` |

On the first launch choose a language, then a name and a password. The app picks a server by itself; you can also enter the address of a server you know.

## Your own server

Open **Set up your own server** on the first screen. You need a VPS with Debian or Ubuntu, its address and the SSH password or key. Details are in [koksha_server](https://github.com/fobiav/koksha_server).

## Languages

English, Russian, Spanish, Portuguese, German, French, Chinese, Japanese, Turkish and Ukrainian. The language is chosen on the first launch and changed in **Settings → Appearance**.

Texts are in `lib/l10n/app_<language>.arb`. To add a language, copy `app_en.arb`, translate the values and run `flutter gen-l10n`: the app picks the new language up by itself. Emoji search words are in `assets/emoji/<language>.json` (optional, made by `tool/gen_emoji.py`).

## Development

The interface is written in Flutter, the core in Rust (`rust/`), the bridge between them is flutter_rust_bridge. The protocol and the embedded server come from [koksha_server](https://github.com/fobiav/koksha_server).

You need Flutter (stable) and Rust (`rustup`), and also:

- Windows: Visual Studio with "Desktop development with C++".
- Android: Android Studio (SDK and NDK).
- Linux: `libgtk-3-dev libx11-dev libxi-dev libsecret-1-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev ninja-build`.

```sh
flutter run -d windows                 # run
flutter test                           # interface tests and look rules
cd rust && cargo test                  # core tests
flutter_rust_bridge_codegen generate   # after a change in rust/src/api or rust/src/error.rs
```

How the code is organized: [ARCHITECTURE.md](ARCHITECTURE.md). Releases are built by GitHub Actions: push a tag like `v0.1.0`.

## License

[AGPL-3.0](LICENSE). Fonts in `assets/fonts` are under the SIL Open Font License 1.1, the voice is processed with DPDFNet (Apache 2.0), Opus (BSD) and ONNX Runtime (MIT), see [rust/voice](rust/voice/README.md); voice messages become text with [TinyASR](https://github.com/dkaraush/tinyasr) (Apache 2.0, in `rust/tinyasr`) and are read with Symphonia (MPL 2.0); emoji names in `assets/emoji` come from emojibase (MIT) and Unicode CLDR; moving emoji in `assets/emoji/animated` are [Noto Animated Emoji](https://googlefonts.github.io/noto-emoji-animation/) by Google (CC BY 4.0, numbers in the files are rounded).
