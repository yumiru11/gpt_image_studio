#!/usr/bin/env bash
# 构建 gpt_image_studio release APK
# 用法: ./build-apk.sh [abi...]   例: ./build-apk.sh arm64-v8a
set -euo pipefail
export FLUTTER_ROOT="$HOME/flutter"
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$FLUTTER_ROOT/bin:$ANDROID_HOME/platform-tools:$PATH"
cd "$(dirname "$0")"

if [ $# -gt 0 ]; then
  ABI=$(IFS=,; echo "$*")
  TARGETS=()
  for a in "$@"; do TARGETS+=(--target-platform "android-${a/arm64-v8a/arm64}"); done
  exec flutter build apk --release -PtargetAbi="$ABI" "${TARGETS[@]}"
else
  exec flutter build apk --release
fi
