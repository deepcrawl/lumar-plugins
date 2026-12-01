#!/usr/bin/env bash
# Check that everything the repo ships agrees with itself: the three host
# manifests, the three marketplaces, the skill frontmatter, the README skills
# table and the changelog. CI runs this on every pull request.
#
# Usage: scripts/validate.sh [--skip-claude]
#   --skip-claude  leave out `claude plugin validate`, which needs Claude Code installed
set -euo pipefail

skip_claude=0
[ "${1:-}" = "--skip-claude" ] && skip_claude=1

cd "$(dirname "$0")/.."

fail=0
err() {
  echo "validate: $*" >&2
  fail=1
}

# The frontmatter block of a SKILL.md, without its --- fences.
frontmatter() {
  awk 'BEGIN{n=0} /^---[[:space:]]*$/{n++; next} n==1{print} n>=2{exit}' "$1"
}

# One frontmatter value, with a value folded over indented lines joined up.
field() {
  frontmatter "$1" | awk -v key="$2" '
    $0 ~ "^" key ":" { sub("^" key ":[[:space:]]*", ""); value = $0; found = 1; next }
    found && /^[[:space:]]/ { sub(/^[[:space:]]+/, ""); value = value " " $0; next }
    found { exit }
    END { print value }
  ' | sed -e 's/^[>|][-+]\{0,1\} *//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/"
}

while IFS= read -r file; do
  jq empty "$file" 2>/dev/null || err "$file is not valid JSON"
done < <(git ls-files '*.json')

for plugin_dir in plugins/*/; do
  plugin_dir=${plugin_dir%/}
  plugin=$(basename "$plugin_dir")
  claude="$plugin_dir/.claude-plugin/plugin.json"
  cursor="$plugin_dir/.cursor-plugin/plugin.json"
  codex="$plugin_dir/.codex-plugin/plugin.json"

  missing=0
  for manifest in "$claude" "$cursor" "$codex"; do
    [ -f "$manifest" ] || { err "missing $manifest"; missing=1; }
  done
  [ "$missing" = 0 ] || continue

  for key in name version description; do
    a=$(jq -r --arg k "$key" '.[$k] // ""' "$claude")
    b=$(jq -r --arg k "$key" '.[$k] // ""' "$cursor")
    c=$(jq -r --arg k "$key" '.[$k] // ""' "$codex")
    if [ "$a" != "$b" ] || [ "$a" != "$c" ]; then
      err "$plugin: '$key' differs across host manifests (claude: $a | cursor: $b | codex: $c)"
    fi
  done

  name=$(jq -r '.name // ""' "$claude")
  version=$(jq -r '.version // ""' "$claude")
  [ "$name" = "$plugin" ] || err "$plugin: manifest name '$name' is not the directory name"

  # Claude Code reads the server from plugin.json; Cursor and Codex read mcp.json.
  if [ -f "$plugin_dir/mcp.json" ]; then
    inline=$(jq -cS '.mcpServers // {}' "$claude")
    shared=$(jq -cS '.mcpServers // {}' "$plugin_dir/mcp.json")
    [ "$inline" = "$shared" ] || err "$plugin: mcpServers in $claude and $plugin_dir/mcp.json differ"
  fi

  for marketplace in .claude-plugin/marketplace.json .cursor-plugin/marketplace.json .agents/plugins/marketplace.json; do
    jq -e --arg n "$plugin" '.plugins | any(.name == $n)' "$marketplace" >/dev/null ||
      err "$plugin is not listed in $marketplace"
  done

  grep -q "^## $version " "$plugin_dir/CHANGELOG.md" 2>/dev/null ||
    err "$plugin: $plugin_dir/CHANGELOG.md has no entry for version $version"

  # Claude Code loads any skills/ directory in the plugin and already gets these
  # skills from the MCP server, so the packaged copy lives where only the Cursor
  # and Codex manifests point.
  [ ! -d "$plugin_dir/skills" ] ||
    err "$plugin: $plugin_dir/skills would load in Claude Code as a second copy; skills belong in packaged-skills/"
  for manifest in "$cursor" "$codex"; do
    [ "$(jq -r '.skills // ""' "$manifest")" = "./packaged-skills/" ] ||
      err "$manifest: skills must be ./packaged-skills/"
  done

  for skill_dir in "$plugin_dir"/packaged-skills/*/; do
    skill_dir=${skill_dir%/}
    skill=$(basename "$skill_dir")
    file="$skill_dir/SKILL.md"
    [ -f "$file" ] || { err "$skill_dir has no SKILL.md"; continue; }

    skill_name=$(field "$file" name)
    description=$(field "$file" description)

    [ "$skill_name" = "$skill" ] || err "$file: name '$skill_name' is not the directory name"
    if ! printf '%s' "$skill" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || [ "${#skill}" -gt 64 ]; then
      err "$file: name must be 1 to 64 lowercase letters, digits and single hyphens"
    fi
    # 1024 characters is the Agent Skills limit, which Cursor and Codex follow.
    if [ -z "$description" ]; then
      err "$file: description is missing"
    elif [ "${#description}" -gt 1024 ]; then
      err "$file: description is ${#description} characters, over the 1024 limit"
    fi

    grep -q "^| \`$skill\` " README.md || err "README.md skills table has no row for $skill"
  done

  while IFS= read -r listed; do
    [ -d "$plugin_dir/packaged-skills/$listed" ] || err "README.md skills table lists $listed, which $plugin does not ship"
  done < <(awk '/^## Skills/{t=1; next} /^## /{t=0} t' README.md | sed -n 's/^| `\([a-z0-9-]*\)` .*/\1/p')
done

if [ "$skip_claude" = 0 ]; then
  if command -v claude >/dev/null 2>&1; then
    for target in . plugins/*/; do
      claude plugin validate --strict "$target" >/dev/null || {
        err "claude plugin validate --strict $target failed; run it to see why"
      }
    done
  else
    err "Claude Code is not installed; install it or pass --skip-claude"
  fi
fi

[ "$fail" = 0 ] && echo "validate: ok"
exit "$fail"
