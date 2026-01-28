#!/usr/bin/env zsh
set -euo pipefail

# This script mirrors the framed site hosted on matthewfabb.com
OUTDIR="$HOME/Documents/richardbday"
TARGET="https://matthewfabb.com/richardbday/current/"
USER_AGENT='MyMirrorBot/1.0 (+mailto:you@example.com)'
WGET_LOG="wget.log"

if ! command -v wget >/dev/null 2>&1; then
  echo "Error: wget not installed. Install it and re-run."
  exit 1
fi

echo "--- robots.txt for http://richardbday.com/ ---"
wget -qO- http://richardbday.com/robots.txt || echo "(no robots.txt found or fetch failed)"
echo "--- robots.txt for https://matthewfabb.com/ ---"
wget -qO- https://matthewfabb.com/robots.txt || echo "(no robots.txt found or fetch failed)"

printf "\nThis script will mirror:\n  %s\ninto\n  %s\n\nProceed? Type y to continue: " "$TARGET" "$OUTDIR"
read REPLY
if [[ "$REPLY" != "y" && "$REPLY" != "Y" ]]; then
  echo "Aborted by user."
  exit 0
fi

mkdir -p "$OUTDIR"
cd "$OUTDIR"

# Mirror the framed site directly (restricted to matthewfabb.com)
nohup wget --mirror --page-requisites --adjust-extension --convert-links --no-parent --domains=matthewfabb.com --wait=1 --random-wait --limit-rate=200k --user-agent="$USER_AGENT" -c "$TARGET" >"$WGET_LOG" 2>&1 &

echo "Started wget mirror in background. Log: $OUTDIR/$WGET_LOG"
echo "To follow progress: tail -f $OUTDIR/$WGET_LOG"
