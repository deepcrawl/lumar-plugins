#!/usr/bin/env bash
# PostToolUse hook: after an edit to anything the repo ships, run the checks CI
# runs, so a manifest, README row or changelog entry left behind shows up now.
set -euo pipefail

path=$(jq -r '.tool_input.file_path // empty')

case "$path" in
  */plugins/* | */README.md | */marketplace.json) ;;
  *) exit 0 ;;
esac

"$CLAUDE_PROJECT_DIR/scripts/validate.sh" --skip-claude >&2 || exit 2
