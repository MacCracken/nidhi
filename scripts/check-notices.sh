#!/usr/bin/env bash
set -euo pipefail

# check-notices.sh -- LICENSE-THIRD-PARTY is shravan's, word for word.
#
#   ./scripts/check-notices.sh            after `cyrius deps`; CI runs it
#   ./scripts/check-notices.sh --write    take the text of the shravan in lib/
#
# The program holds shravan, which is ported in part from libopus, libFLAC, FFmpeg and
# others. Their notices have to go along with it. shravan's bundle opens with them, as
# comments, so this finds out when a newer shravan brings other ones.

cd "$(dirname "$0")/.."

TEXT=LICENSE-THIRD-PARTY
BUNDLE=lib/shravan.cyr

# The first module of the bundle, without its own three lines and the comment marks.
notices() {
    awk '/^# --- .*\.cyr ---$/{if (on || $0 != "# --- notices.cyr ---") exit; on=1; next} on && NF' "$BUNDLE" \
        | tail -n +4 | sed -e 's/^# \{0,1\}//'
}

[ "$(notices | wc -l)" -gt 100 ] || { echo "$BUNDLE does not open with its notices: shravan has to be 2.12.11 or later"; exit 1; }
case "${1:-}" in
    --write) notices > "$TEXT"; echo "wrote $TEXT ($(wc -l < "$TEXT") lines)" ;;
    "") notices | cmp -s - "$TEXT" || { echo "$TEXT is not the one in $BUNDLE: run ./scripts/check-notices.sh --write"; exit 1; }
        echo "notices: $TEXT is that of $BUNDLE" ;;
    *) echo "usage: $0 [--write]"; exit 2 ;;
esac
