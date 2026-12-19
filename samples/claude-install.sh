#!/bin/sh
# Install Claude Code if missing, then set its statusline, which feeds the
# waybar claude-usage module. Safe to run again. Needs curl, bash and jq.
set -eu
LOCAL=$(dirname "$(dirname "$(readlink -f "$0")")")
settings=$HOME/.claude/settings.json

for cmd in curl bash jq; do
	command -v "$cmd" >/dev/null || { echo "Missing $cmd" >&2; exit 1; }
done

# The official installer puts claude in ~/.local/bin
if ! command -v claude >/dev/null && [ ! -x "$HOME/.local/bin/claude" ]; then
	echo "Installing Claude Code"
	# Downloaded first: a failed download must not run a partial script
	installer=$(curl -fsSL https://claude.ai/install.sh)
	printf '%s\n' "$installer" | bash
fi

mkdir -p "$HOME/.claude"
ln -sfn "$LOCAL/user_conf/claude/statusline" "$HOME/.claude/statusline"

# Other settings and an already set statusline are kept
[ -s "$settings" ] || echo '{}' >"$settings"
# shellcheck disable=SC2088
new=$(jq --arg cmd '~/.claude/statusline' \
	'.statusLine //= {type: "command", command: $cmd}' "$settings")
printf '%s\n' "$new" >"$settings"
echo "Claude Code statusline set"
