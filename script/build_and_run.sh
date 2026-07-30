#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

export PATH="$ROOT_DIR/bin:$PATH"

stop_repo_processes() {
  local pid process_cwd
  for pid in $(pgrep -x buzz-relay 2>/dev/null || true) $(pgrep -x buzz-desktop 2>/dev/null || true); do
    process_cwd="$(lsof -a -p "$pid" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')"
    if [[ "$process_cwd" == "$ROOT_DIR"* ]]; then
      kill "$pid" 2>/dev/null || true
    fi
  done
}

repo_desktop_is_running() {
  local pid process_cwd
  for pid in $(pgrep -x buzz-desktop 2>/dev/null || true); do
    process_cwd="$(lsof -a -p "$pid" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')"
    if [[ "$process_cwd" == "$ROOT_DIR"* ]]; then
      return 0
    fi
  done
  return 1
}

start_core_services() {
  if ! docker info >/dev/null 2>&1; then
    echo "Docker is unavailable. Start Colima with: colima start --cpu 4 --memory 8 --disk 60" >&2
    exit 1
  fi
  docker compose -f "$ROOT_DIR/docker-compose.yml" up -d postgres redis minio minio-init
}

prepare_sidecars() {
  local bin target target_dir
  cd "$ROOT_DIR"
  cargo build -p buzz-acp -p buzz-agent -p buzz-dev-mcp -p git-credential-nostr -p buzz-cli
  target="$(rustc -vV | sed -n 's|host: ||p')"
  target_dir="$(cargo metadata --format-version 1 --no-deps | node -p "JSON.parse(require('fs').readFileSync(0, 'utf8')).target_directory")"
  mkdir -p "$ROOT_DIR/desktop/src-tauri/binaries"
  for bin in buzz-acp buzz-agent buzz-dev-mcp git-credential-nostr buzz; do
    cp "$target_dir/debug/$bin" "$ROOT_DIR/desktop/src-tauri/binaries/$bin-$target"
    chmod +x "$ROOT_DIR/desktop/src-tauri/binaries/$bin-$target"
  done
}

run_foreground() {
  stop_repo_processes
  start_core_services
  prepare_sidecars
  cd "$ROOT_DIR"
  exec "$ROOT_DIR/bin/just" dev
}

check_runtime() {
  if curl --silent --fail --max-time 1 http://127.0.0.1:8080/_readiness >/dev/null \
    && repo_desktop_is_running; then
    echo "Buzz desktop and relay are ready."
    return
  fi
  echo "Buzz is not fully running. Start it with: $0" >&2
  exit 1
}

case "$MODE" in
  run)
    run_foreground
    ;;
  --debug|debug)
    export RUST_BACKTRACE=full
    export RUST_LOG="${RUST_LOG:-debug}"
    run_foreground
    ;;
  --telemetry|telemetry)
    exec /usr/bin/log stream --info --style compact \
      --predicate 'process == "buzz-desktop" OR process == "buzz-relay"'
    ;;
  --check|check)
    check_runtime
    ;;
  *)
    echo "usage: $0 [run|--debug|--telemetry|--check]" >&2
    exit 2
    ;;
esac
