#!/usr/bin/env bash
# Builds rust/src/ext/vm.wasm, the JavaScript engine of extensions (QuickJS compiled to
# WebAssembly), from rust/ext_vm. Needed only after a change there.
# WASI_SDK is the folder of wasi-sdk 27 (github.com/WebAssembly/wasi-sdk/releases).
set -euo pipefail
cd "$(dirname "$0")/../rust/ext_vm"
: "${WASI_SDK:?the folder of wasi-sdk}"
export CC_wasm32_wasip1="$WASI_SDK/bin/clang" AR_wasm32_wasip1="$WASI_SDK/bin/llvm-ar"
export CFLAGS_wasm32_wasip1="--sysroot=$WASI_SDK/share/wasi-sysroot"
target=$(mktemp -d)
trap 'rm -rf "$target"' EXIT
rustup target add wasm32-wasip1
cargo build --release --locked --target wasm32-wasip1 --target-dir "$target"
cp "$target/wasm32-wasip1/release/koksha_ext_vm.wasm" ../src/ext/vm.wasm
