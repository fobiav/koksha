# Koksha

The Koksha messenger: a Flutter interface, a Rust core (`rust/`) and flutter_rust_bridge between them. The server and the protocol are in `fobiav/koksha_server`.

- Read `ARCHITECTURE.md` first. The main rule: every cross-cutting concern has exactly one mechanism (theme and components, actions, settings, texts, errors, network in the core). Do not add parallel ones.
- To change a feature, rewrite it so that it does the new thing cleanly; do not add a layer on top of the old code. No workarounds stacked on workarounds. A workaround found in existing code is reported first (what it is and whether it can be rewritten cleanly) and rewritten only when the owner agrees.
- Screens are built only from `lib/ui/kit` and theme tokens, and every gap, corner, icon and height comes from their scale; `tool/design_rules.dart` checks it (part of `flutter test`). The rules are in `ARCHITECTURE.md`, "Look rules". Never correct a position by a few pixels: fix the layout.
- Code, comments and docs are in English. Interface texts live only in `lib/l10n/app_*.arb`; `app_en.arb` is the template, and a new text is added to all languages.
- Flutter 3.50+: Material is imported as `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- After a change in `rust/src/api` or `rust/src/error.rs` run `flutter_rust_bridge_codegen generate` and commit the result.
- Before a commit: `tool/format.sh`, `flutter analyze`, `flutter test`; in `rust/`: `cargo fmt --all`, `cargo clippy --workspace --all-targets -- -D warnings`, `cargo test --workspace`.
- Windows code in the core can be checked on Linux: `cargo clippy --target x86_64-pc-windows-gnu -- -D warnings`.
- `KOKSHA_SCREENS=<folder> flutter test tool/screens_test.dart` draws the screens with sample data.
- The repository is public: no secrets, addresses of private servers or personal data.
