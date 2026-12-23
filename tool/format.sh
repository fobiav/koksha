#!/usr/bin/env bash
# Formats the Dart code, except generated files. Arguments go to `dart format`.
set -euo pipefail
cd "$(dirname "$0")/.."
git ls-files --cached --others --exclude-standard '*.dart' |
  grep -vE '^(lib/core/rust/bridge/|lib/l10n/|rust_builder/)' |
  while read -r f; do [ -f "$f" ] && echo "$f"; done |
  xargs dart format --line-length 120 "$@"
