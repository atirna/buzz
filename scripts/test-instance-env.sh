#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# `just dev` sources instance-env.sh from desktop/. A main checkout must keep
# the ordinary Buzz identity there instead of being mistaken for a worktree.
result="$({
  cd "$repo_root/desktop"
  unset BUZZ_INSTANCE_SLUG BUZZ_WORKTREE_LABEL VITE_DEV_BRANCH
  source ../scripts/instance-env.sh
  printf '%s\n' "${BUZZ_TAURI_CONFIG}"
  printf 'worktree_label=%s\n' "${BUZZ_WORKTREE_LABEL:-}"
})"

grep -q '"productName":"Buzz Dev"' <<<"$result"
grep -q '"identifier":"xyz.block.buzz.app.dev"' <<<"$result"
grep -q '^worktree_label=$' <<<"$result"

printf 'ok: main checkout sourced from desktop keeps the normal Buzz dev identity\n'
