#!/usr/bin/env bash
# Job 1 of 3: pick up today's claims file from the provider and move it to processing.
set -euo pipefail
. "$(dirname "$0")/common.sh"
f=$INBOUND/claims_$BATCH_DATE.csv
if [ ! -f "$f" ]; then
  log ERROR "input file not found: $f"
  exit 2
fi
mv "$f" "$PROCESSING/"
log INFO "received $(basename "$f"): $(wc -l < "$PROCESSING/$(basename "$f")") lines, $(stat -c %s "$PROCESSING/$(basename "$f")") bytes"
