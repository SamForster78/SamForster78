#!/bin/bash
# Copies the recorded words from a Spelling Check checkout into this app.
# Usage: scripts/import_speech.sh /path/to/spelling
set -euo pipefail
from="${1:?Usage: scripts/import_speech.sh /path/to/spelling}/Spelling/Speech"
to="$(cd "$(dirname "$0")/.." && pwd)/Spelloop/Speech"
[ -d "$from" ] || { echo "No recordings in $from" >&2; exit 1; }
cp "$from"/*.m4a "$to/"
echo "Copied $(ls "$to"/*.m4a | wc -l | tr -d ' ') recordings."
