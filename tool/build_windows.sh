#!/usr/bin/env bash
# Builds the Windows app on Linux.
#
#   tool/build_windows.sh <folder of a previous build> <where to put the new one>
#
# Builds what changes: the interface code (gen_snapshot.exe through Wine), the core (MinGW) and
# the assets. The rest (koksha.exe and plugin libraries) comes from a previous full build
# (koksha-windows of the "Release" workflow), so after changes in windows/ or in plugins with
# Windows code (pubspec.lock) a full build on Windows is needed.
#
# Needs: flutter, the rustup target x86_64-pc-windows-gnu, Ubuntu packages
# wine64 gcc-mingw-w64-x86-64-posix g++-mingw-w64-x86-64-posix unzip.
set -euo pipefail

base=$(realpath "$1")
mkdir -p "$2"
out=$(realpath "$2")
cd "$(dirname "$0")/.."
root=$PWD
flutter=$(dirname "$(dirname "$(realpath "$(command -v flutter)")")")
cache=$flutter/bin/cache
engine=$(cat "$flutter/bin/internal/engine.version")
work=$root/build/windows_cross
tools=$work/engine-$engine
mkdir -p "$work"

# The engine of the previous build must be the same version as the compiler.
if [ ! -f "$tools/gen_snapshot.exe" ]; then
  curl -sSfL -o "$work/engine.zip" \
    "https://storage.googleapis.com/flutter_infra_release/flutter/$engine/windows-x64-release/windows-x64-flutter.zip"
  unzip -qo "$work/engine.zip" -d "$tools"
  rm "$work/engine.zip"
fi
cmp "$tools/flutter_windows.dll" "$base/flutter_windows.dll" || {
  echo "the previous build uses another Flutter version: a full build is needed" >&2
  exit 1
}

echo "== core"
target=x86_64-pc-windows-gnu
(cd rust && cargo build --release --lib --target "$target")

echo "== assets"
rm -rf "$work/bundle"
flutter build bundle --release --no-pub --target-platform=linux-x64 --asset-dir="$work/bundle/flutter_assets"
rm -rf "$work/bundle/flutter_assets/native_assets" "$work/bundle/flutter_assets/.last_build_id"
cp "$base/data/flutter_assets/NativeAssetsManifest.json" "$work/bundle/flutter_assets/"

echo "== interface code"
registrant=file://$root/.dart_tool/flutter_build/dart_plugin_registrant.dart
"$cache/dart-sdk/bin/dartaotruntime" "$cache/dart-sdk/bin/snapshots/frontend_server_aot.dart.snapshot" \
  --sdk-root "$cache/artifacts/engine/common/flutter_patched_sdk_product/" \
  --target=flutter --no-print-incremental-dependencies \
  -Ddart.vm.profile=false -Ddart.vm.product=true \
  --delete-tostring-package-uri=dart:ui --delete-tostring-package-uri=package:flutter \
  --aot --tfa --target-os windows \
  --packages .dart_tool/package_config.json \
  --output-dill "$work/app.dill" \
  --source "$registrant" --source package:flutter/src/dart_plugin_registrant.dart \
  "-Dflutter.dart_plugin_registrant=$registrant" \
  --verbosity=error "package:koksha/${TARGET:-main.dart}"
# A clean environment: Wine crashes with extra variables.
(cd "$work" && env -i HOME="$HOME" PATH=/usr/bin:/bin WINEPREFIX="$work/wine" WINEDEBUG=-all \
  /usr/lib/wine/wine64 "$tools/gen_snapshot.exe" --deterministic \
  --snapshot_kind=app-aot-elf --elf=app.so --strip app.dill)

echo "== packing"
rm -rf "${out:?}"/*
cp -r "$base"/. "$out"/
rm -rf "$out/data/flutter_assets"
cp -r "$work/bundle/flutter_assets" "$out/data/"
cp "$work/app.so" "$out/data/app.so"
x86_64-w64-mingw32-strip -o "$out/koksha_core.dll" "rust/target/$target/release/koksha_core.dll"
# Without it a core built with MinGW does not load (in a Windows build it is inside).
cp "$(ls -t rust/target/$target/release/build/webview2-com-sys-*/out/x64/WebView2Loader.dll | head -1)" "$out/"
chmod -R u+rw,go+r "$out"
echo "done: $out"
