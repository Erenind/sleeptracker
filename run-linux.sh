#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
release_bundle="$script_dir/build/linux/x64/release/bundle"
debug_bundle="$script_dir/build/linux/x64/debug/bundle"

if [[ -x "$release_bundle/sleeptracker" ]]; then
  bundle_dir="$release_bundle"
elif [[ -x "$debug_bundle/sleeptracker" ]]; then
  bundle_dir="$debug_bundle"
else
  echo "未找到 Linux 构建，请先运行：nix-shell --run 'flutter build linux --release'" >&2
  exit 1
fi

export LD_LIBRARY_PATH="$bundle_dir/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$bundle_dir/sleeptracker" "$@"
