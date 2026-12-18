#!/usr/bin/env bash
# Add a timestamped entry to today's journal log and open it for editing.
#
# Usage: journal-entry.sh [notes-dir]
#
# The notes folder is, in order of preference:
#   1. the first argument
#   2. $NOTES_HOME
# Entries go in <notes-dir>/log/YYYY-MM-DD.md under a "## HH:MM" heading.
#
# The file opens in Obsidian (Windows, Git Bash). The notes folder must be
# inside an Obsidian vault. If Obsidian isn't available, the entry is still
# created and the script exits with an error naming the file.
set -euo pipefail

NOTES_DIR="${1:-${NOTES_HOME:-}}"
if [[ -z "$NOTES_DIR" ]]; then
    echo "Error: no notes folder. Pass one as an argument or set NOTES_HOME." >&2
    exit 1
fi
if [[ ! -d "$NOTES_DIR" ]]; then
    echo "Error: notes folder not found: $NOTES_DIR" >&2
    exit 1
fi

LOG_DIR="$NOTES_DIR/log"
mkdir -p "$LOG_DIR"

FILE="$LOG_DIR/$(date +%Y-%m-%d).md"
HEADER="## $(date +%H:%M)"

if [[ -f "$FILE" ]]; then
    printf '\n%s\n\n\n' "$HEADER" >> "$FILE"
else
    printf '%s\n\n\n' "$HEADER" > "$FILE"
fi

# Obsidian takes a percent-encoded absolute path in an obsidian:// link.
urlencode() {
    local LC_ALL=C s="$1" i c
    for ((i = 0; i < ${#s}; i++)); do
        c="${s:i:1}"
        case "$c" in
            [a-zA-Z0-9.~_-]) printf '%s' "$c" ;;
            *) printf '%%%02X' "$(( $(printf '%d' "'$c") & 255 ))" ;;
        esac
    done
}

# Obsidian is available if its obsidian:// handler points to a program that exists.
OBSIDIAN_EXE="$(reg.exe query 'HKCR\obsidian\shell\open\command' //ve 2>/dev/null |
    sed -n 's/.*REG_SZ *"\([^"]*\)".*/\1/p')" || true
if [[ -z "$OBSIDIAN_EXE" || ! -f "$OBSIDIAN_EXE" ]]; then
    echo "Error: Obsidian is not available (not installed, or obsidian:// links aren't registered)." >&2
    echo "Your entry was still added to: $FILE" >&2
    echo "Install Obsidian from https://obsidian.md and open it once, then try again." >&2
    exit 1
fi

URI="obsidian://open?path=$(urlencode "$(cygpath -aw "$FILE")")"
rundll32.exe url.dll,FileProtocolHandler "$URI"
