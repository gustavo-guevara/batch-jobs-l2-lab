#!/usr/bin/env bash
# INC-01: the 02:00 run finds no provider file. The file arrives late (~2 minutes after this script).
cd "$(dirname "$0")/.."; D=$(date +%Y%m%d); B=/var/lib/claims-batch
bash incidents/reset.sh >/dev/null
sudo systemctl start claims-receive 2>/dev/null
# the provider's SFTP upload finally lands, late
sudo nohup bash -c "exec -a claims-late-drop bash -c 'sleep 120; bash $PWD/scripts/make_file.sh /tmp/claims_$D.csv normal; chown batch: /tmp/claims_$D.csv; mv /tmp/claims_$D.csv $B/inbound/'" >/dev/null 2>&1 &
sleep 2
echo ">>> $(date +%T) Ticket (P2, batch monitoring): 'ALERT claims-receive failed. Process and report did not run. Finance needs the report at 07:00.'"
echo ">>> Follow RUNBOOK.md INC-01."
