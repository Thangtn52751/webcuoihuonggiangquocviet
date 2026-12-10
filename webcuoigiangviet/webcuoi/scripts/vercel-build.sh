#!/usr/bin/env bash
set -euo pipefail

export PATH="${PWD}/.flutter-sdk/bin:${PATH}"

# Serve the public website and API from the same domain.
BUILD_ARGS=(
  build web --release --no-pub
  "--dart-define=API_BASE_URL=${API_BASE_URL:-https://webcuoihuonggiangquocviet.vercel.app/api}"
  "--dart-define=INVITATION_SLUG=${INVITATION_SLUG:-quoc-viet-huong-giang}"
)

flutter "${BUILD_ARGS[@]}"

if [[ ! -f "build/web/index.html" ]]; then
  echo "Flutter Web output is missing: build/web/index.html" >&2
  exit 1
fi
