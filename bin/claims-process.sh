#!/usr/bin/env bash
# Job 2 of 3: validate each claim and write it to the ledger.
# Manual reruns:  claims-process.sh [--start-line N]     (N = line of the file to start from; line 1 is the header)
set -euo pipefail
. "$(dirname "$0")/common.sh"
START=2
[ "${1:-}" = "--start-line" ] && START=$2

LOCK=$STATE/claims-process.lock
if [ -f "$LOCK" ]; then
  log ERROR "another instance is running (lock $LOCK: $(cat "$LOCK")), exiting"
  exit 1
fi
echo "pid=$$ started=$(date '+%F %T')" > "$LOCK"
trap 'rm -f "$LOCK"' EXIT

f=$PROCESSING/claims_$BATCH_DATE.csv
[ -f "$f" ] || { log ERROR "nothing to process: $f not found"; exit 2; }
log INFO "processing $(basename "$f") from line $START"

n=0; line=0
while IFS=, read -r claim_id member_id amount; do
  line=$((line + 1))
  [ "$line" -lt "$START" ] && continue
  if ! [[ "$amount" =~ ^[0-9]+\.[0-9]{2}$ ]]; then
    log ERROR "invalid amount '$amount' at line $line (claim $claim_id). $n claims written in this run before the error"
    exit 1
  fi
  echo "$BATCH_DATE,$claim_id,$amount" >> "$LEDGER"
  n=$((n + 1))
  [ $((n % 200)) -eq 0 ] && log INFO "$n claims written"
  sleep 0.005
done < "$f"

if [ "$n" -lt "${MIN_RECORDS:-0}" ]; then
  log ERROR "only $n claims processed, expected at least $MIN_RECORDS"
  exit 3
fi
mv "$f" "$ARCHIVE/"
log INFO "done: $n claims written to the ledger"
