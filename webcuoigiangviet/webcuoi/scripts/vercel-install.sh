#!/usr/bin/env bash
set -Eeuo pipefail

stage="locating the repository"
trap 'status=$?; printf "Vercel install failed at %s (exit %s). Check the error immediately above.\n" "$stage" "$status" >&2; exit "$status"' ERR

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project_dir="$(cd -- "$script_dir/.." && pwd)"
repo_dir="$(cd -- "$project_dir/../.." && pwd)"
flutter_version="3.47.0"
flutter_dir="$project_dir/.flutter-sdk"

stage="server npm ci"
printf '\n[1/4] Installing server dependencies from server/package-lock.json\n'
cd -- "$repo_dir/server"
if [[ ! -f package.json || ! -f package-lock.json ]]; then
  printf 'Missing server/package.json or server/package-lock.json in the deployment checkout.\n' >&2
  exit 1
fi
node --version
npm --version
npm ci --omit=dev

stage="Flutter SDK checkout"
printf '\n[2/4] Preparing Flutter %s\n' "$flutter_version"
cd -- "$project_dir"
if [[ ! -x "$flutter_dir/bin/flutter" ]]; then
  git clone --depth 1 --single-branch --branch "$flutter_version" \
    https://github.com/flutter/flutter.git "$flutter_dir"
fi
git config --global --add safe.directory "$flutter_dir"
export PATH="$flutter_dir/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true

stage="Flutter web precache"
printf '\n[3/4] Downloading Flutter web build tools\n'
flutter precache --web

stage="Flutter pub get"
printf '\n[4/4] Installing Flutter packages\n'
flutter pub get
