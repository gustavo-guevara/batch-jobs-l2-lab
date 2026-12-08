#!/usr/bin/env bash
# Job 3 of 3: daily paid-claims report for finance (count and total for the batch date).
set -euo pipefail
. "$(dirname "$0")/common.sh"
out=$OUTPUT/report_$BATCH_DATE.csv
touch "$LEDGER"
awk -F, -v d="$BATCH_DATE" '$1 == d { n++; t += $3 } END { printf "batch_date,claims,total\n%s,%d,%.2f\n", d, n, t }' "$LEDGER" > "$out"
log INFO "report written: $out -> $(tail -1 "$out")"
