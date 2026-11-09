#!/usr/bin/env bash
# Copies the current Claude Code session transcript into this project's .claude/sessions/,
# so every session is kept alongside the project (extra material and evidence of AI use,
# required by section 5.3 of the project specification).
#
# Triggered by the Stop, PreCompact and SessionEnd hooks (see .claude/settings.json).
# Input: hook JSON on stdin; uses the transcript_path field.
# Can also be run by hand to import older sessions:
#   echo '{"transcript_path":"/path/<id>.jsonl"}' | .claude/hooks/save-session.sh
#
# Never exits with code 2 (on the Stop hook that would keep Claude from stopping).
set -uo pipefail

input="$(cat)"
transcript="$(jq -r '.transcript_path // empty' <<<"$input" 2>/dev/null)"

# Nothing to copy (e.g., a session without a transcript on disk).
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0

project="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
dest="$project/.claude/sessions"
mkdir -p "$dest" || { echo "save-session: cannot create $dest" >&2; exit 1; }

# Main transcript (<session_id>.jsonl).
cp -p "$transcript" "$dest/" || { echo "save-session: failed to copy $transcript" >&2; exit 1; }

# Session side directory (subagents, tool results), if present.
side="${transcript%.jsonl}"
if [ -d "$side" ]; then
  rsync -a "$side/" "$dest/$(basename "$side")/" \
    || { echo "save-session: failed to copy $side" >&2; exit 1; }
fi

exit 0
