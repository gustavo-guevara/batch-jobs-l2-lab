#!/usr/bin/env bash
# Is today's batch correct? 1000 claims in the ledger, no duplicates, report matching the ledger.
D=${BATCH_DATE:-$(date +%Y%m%d)}; B=/var/lib/claims-batch; want=${1:-1000}
rows=$(sudo grep -c "^$D," $B/ledger.csv 2>/dev/null); rows=${rows:-0}
dups=$(sudo grep "^$D," $B/ledger.csv 2>/dev/null | cut -d, -f2 | sort | uniq -d | wc -l)
rep=$(sudo tail -1 $B/output/report_$D.csv 2>/dev/null | cut -d, -f2)
echo "ledger rows: $rows (expected $want)   duplicated claim ids: $dups (expected 0)   report claims: ${rep:-none} (expected $want)"
[ "$rows" = "$want" ] && [ "$dups" = 0 ] && [ "$rep" = "$want" ] && echo "correct" || echo "not yet"
