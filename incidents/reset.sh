#!/usr/bin/env bash
# Clean today's batch so any incident can start from zero.
D=$(date +%Y%m%d); B=/var/lib/claims-batch
cd "$(dirname "$0")/.."
sudo systemctl reset-failed 'claims-*' 2>/dev/null
sudo pkill -f claims-late-drop 2>/dev/null
sudo rm -f $B/inbound/* $B/processing/* $B/archive/claims_$D.csv $B/output/report_$D.csv $B/state/* $B/alerts.log $B/rejects_* $B/*.orig 2>/dev/null
[ -f $B/ledger.csv ] && sudo sed -i "/^$D,/d" $B/ledger.csv
sudo install -m 644 config/batch.conf /etc/claims-batch/
echo "today's batch ($D) reset"
