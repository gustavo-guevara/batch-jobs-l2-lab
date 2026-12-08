#!/usr/bin/env bash
# INC-02: the provider file has a bad record in the middle.
cd "$(dirname "$0")/.."; D=$(date +%Y%m%d); B=/var/lib/claims-batch
bash incidents/reset.sh >/dev/null
bash scripts/make_file.sh /tmp/claims_$D.csv bad
sudo install -o batch -g batch -m 644 /tmp/claims_$D.csv $B/inbound/ && rm -f /tmp/claims_$D.csv
sudo systemctl start claims-receive
sleep 12
echo ">>> $(date +%T) Ticket (P2, batch monitoring): 'ALERT claims-process failed. Just rerun it so the report goes out?'"
echo ">>> Before you rerun anything: Follow RUNBOOK.md INC-02."
