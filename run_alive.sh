#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-both}"
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
ANDROID_LOG="/tmp/alive-android.log"
IOS_LOG="/tmp/alive-ios.log"
FLUTTER_BUILD_MODE="${FLUTTER_BUILD_MODE:-release}"

ALIVE_AMAP_IOS_KEY="${ALIVE_AMAP_IOS_KEY:-}"
ALIVE_AMAP_ANDROID_KEY="${ALIVE_AMAP_ANDROID_KEY:-}"
ALIVE_GLM_API_KEY="${ALIVE_GLM_API_KEY:-}"
AMAP_ANDROID_KEY="${AMAP_ANDROID_KEY:-${ALIVE_AMAP_ANDROID_KEY}}"
AMAP_DEFINE_ARGS=()
LOCK_FILE=""

build_mode_flag() {
  case "$FLUTTER_BUILD_MODE" in
    release)
      printf "%s" "--release"
      ;;
    profile)
      printf "%s" "--profile"
      ;;
    debug)
      printf "%s" "--debug"
      ;;
    *)
      echo "FLUTTER_BUILD_MODE 仅支持 debug/profile/release，当前值: ${FLUTTER_BUILD_MODE}" >&2
      exit 1
      ;;
  esac
}

acquire_single_instance_lock() {
  local name="$1"
  LOCK_FILE="/tmp/${name}.lock"

  if [ -f "$LOCK_FILE" ]; then
    local existing_pid=""
    existing_pid="$(cat "$LOCK_FILE" 2>/dev/null || true)"
    if [ -n "$existing_pid" ] && kill -0 "$existing_pid" 2>/dev/null; then
      echo "已有运行中的 ${name}（PID: ${existing_pid}）。请先结束后再重试。" >&2
      exit 1
    fi
    rm -f "$LOCK_FILE"
  fi

  printf "%s" "$$" >"$LOCK_FILE"
  trap 'rm -f "$LOCK_FILE"' EXIT INT TERM
}

assert_no_existing_ios_run() {
  local device_id="$1"
  if pgrep -af "flutter_tools.snapshot run -d ${device_id}" >/dev/null 2>&1; then
    echo "检测到该设备已有 flutter run 会话（${device_id}），为避免并发卡死，本次已取消。" >&2
    echo "可先执行：pkill -f \"flutter_tools.snapshot run -d ${device_id}\"" >&2
    exit 1
  fi
}

if command -v flutter >/dev/null 2>&1; then
  FLUTTER_BIN="flutter"
elif [ -x "$HOME/development/flutter/bin/flutter" ]; then
  FLUTTER_BIN="$HOME/development/flutter/bin/flutter"
else
  echo "未找到 flutter，请先安装或配置 PATH。" >&2
  exit 1
fi

if command -v adb >/dev/null 2>&1; then
  adb kill-server >/dev/null 2>&1 || true
  adb start-server >/dev/null 2>&1 || true
fi

find_connected_device_id() {
  local platform="$1"
  "$FLUTTER_BIN" devices 2>/dev/null | awk -F'•' -v target="$platform" '
    NF >= 3 {
      id = $2
      device_platform = $3
      gsub(/^[ \t]+|[ \t]+$/, "", id)
      gsub(/^[ \t]+|[ \t]+$/, "", device_platform)
      if (target == "ios" && device_platform ~ /^ios/) {
        print id
        exit
      }
      if (target == "android" && device_platform ~ /^android/) {
        print id
        exit
      }
    }
  '
}

find_connected_real_ios_device_id() {
  "$FLUTTER_BIN" devices --machine 2>/dev/null | python3 -c '
import json
import sys

devices = json.load(sys.stdin)
for item in devices:
    if item.get("targetPlatform") == "ios" and not item.get("emulator", False):
        print(item.get("id", ""))
        break
'
}

build_amap_define_args() {
  AMAP_DEFINE_ARGS=()
  if [ -n "$ALIVE_AMAP_IOS_KEY" ]; then
    AMAP_DEFINE_ARGS+=("--dart-define=ALIVE_AMAP_IOS_KEY=${ALIVE_AMAP_IOS_KEY}")
  fi
  if [ -n "$ALIVE_AMAP_ANDROID_KEY" ]; then
    AMAP_DEFINE_ARGS+=("--dart-define=ALIVE_AMAP_ANDROID_KEY=${ALIVE_AMAP_ANDROID_KEY}")
  fi
  if [ -n "$AMAP_ANDROID_KEY" ]; then
    AMAP_DEFINE_ARGS+=("--dart-define=AMAP_ANDROID_KEY=${AMAP_ANDROID_KEY}")
  fi
  if [ -n "$ALIVE_GLM_API_KEY" ]; then
    AMAP_DEFINE_ARGS+=("--dart-define=ALIVE_GLM_API_KEY=${ALIVE_GLM_API_KEY}")
  fi
}

find_emulator_id() {
  local platform="$1"
  local target_platform="android"
  if [ "$platform" = "ios" ]; then
    target_platform="ios"
  fi

  "$FLUTTER_BIN" emulators 2>/dev/null | awk -F'•' -v target="$target_platform" '
    NF >= 4 {
      id = $1
      emulator_platform = $4
      gsub(/^[ \t]+|[ \t]+$/, "", id)
      gsub(/^[ \t]+|[ \t]+$/, "", emulator_platform)
      if (emulator_platform == target) {
        print id
        exit
      }
    }
  '
}

ensure_device_ready() {
  local platform="$1"
  local device_id=""

  device_id="$(find_connected_device_id "$platform")"
  if [ -n "$device_id" ]; then
    printf "%s\n" "$device_id"
    return 0
  fi

  local emulator_id=""
  emulator_id="$(find_emulator_id "$platform")"
  if [ -z "$emulator_id" ]; then
    echo "未找到可用的 ${platform} 模拟器，请先在 flutter emulators 中创建。" >&2
    return 1
  fi

  echo "正在启动 ${platform} 模拟器：$emulator_id" >&2
  "$FLUTTER_BIN" emulators --launch "$emulator_id" >/dev/null 2>&1 || true

  local retries=40
  while [ "$retries" -gt 0 ]; do
    device_id="$(find_connected_device_id "$platform")"
    if [ -n "$device_id" ]; then
      printf "%s\n" "$device_id"
      return 0
    fi
    retries=$((retries - 1))
    sleep 2
  done

  echo "${platform} 设备未就绪，请检查模拟器状态。" >&2
  return 1
}

run_ios_foreground() {
  local device_id
  local mode_flag
  acquire_single_instance_lock "alive-ios"
  device_id="$(ensure_device_ready "ios")"
  assert_no_existing_ios_run "$device_id"
  build_amap_define_args
  mode_flag="$(build_mode_flag)"
  echo "启动 iOS（${device_id}，模式：${FLUTTER_BUILD_MODE}）..."
  "$FLUTTER_BIN" run "$mode_flag" -d "${device_id}" "${AMAP_DEFINE_ARGS[@]}"
}

run_ios_real_foreground() {
  local device_id
  local mode_flag
  acquire_single_instance_lock "alive-ios-real"

  if [ -z "$ALIVE_AMAP_IOS_KEY" ]; then
    echo "未设置 ALIVE_AMAP_IOS_KEY，将继续启动；地图功能可能提示未配置。" >&2
  fi

  device_id="$(find_connected_real_ios_device_id)"
  if [ -z "$device_id" ]; then
    echo "未检测到已连接的 iOS 真机。请先连接并信任设备。" >&2
    exit 1
  fi

  assert_no_existing_ios_run "$device_id"
  build_amap_define_args
  mode_flag="$(build_mode_flag)"
  echo "启动 iOS 真机（${device_id}，模式：${FLUTTER_BUILD_MODE}）..."
  "$FLUTTER_BIN" run "$mode_flag" -d "${device_id}" "${AMAP_DEFINE_ARGS[@]}"
}

run_android_foreground() {
  local device_id
  local mode_flag
  device_id="$(ensure_device_ready "android")"
  build_amap_define_args
  mode_flag="$(build_mode_flag)"
  echo "启动 Android（${device_id}，模式：${FLUTTER_BUILD_MODE}）..."
  "$FLUTTER_BIN" run "$mode_flag" -d "${device_id}" "${AMAP_DEFINE_ARGS[@]}"
}

run_both_background() {
  local ios_device_id
  local android_device_id
  local mode_flag

  ios_device_id="$(ensure_device_ready "ios")"
  android_device_id="$(ensure_device_ready "android")"
  mode_flag="$(build_mode_flag)"
  build_amap_define_args

  echo "后台启动 iOS（${ios_device_id}，模式：${FLUTTER_BUILD_MODE}）... 日志：${IOS_LOG}"
  nohup "$FLUTTER_BIN" run "$mode_flag" -d "${ios_device_id}" "${AMAP_DEFINE_ARGS[@]}" >"${IOS_LOG}" 2>&1 &
  local ios_pid=$!

  sleep 8

  echo "后台启动 Android（${android_device_id}，模式：${FLUTTER_BUILD_MODE}）... 日志：${ANDROID_LOG}"
  nohup "$FLUTTER_BIN" run "$mode_flag" -d "${android_device_id}" "${AMAP_DEFINE_ARGS[@]}" >"${ANDROID_LOG}" 2>&1 &
  local android_pid=$!

  echo "已启动双端。"
  echo "iOS PID: ${ios_pid}"
  echo "Android PID: ${android_pid}"
  echo "查看日志：tail -f ${IOS_LOG}"
  echo "查看日志：tail -f ${ANDROID_LOG}"
}

cd "$ROOT_DIR"
"$FLUTTER_BIN" pub get

case "$MODE" in
  ios)
    run_ios_foreground
    ;;
  ios-real)
    run_ios_real_foreground
    ;;
  android)
    run_android_foreground
    ;;
  both)
    run_both_background
    ;;
  *)
    echo "用法: ./run_alive.sh [ios|ios-real|android|both]" >&2
    exit 1
    ;;
esac
