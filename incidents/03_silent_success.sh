#!/usr/bin/env bash
# INC-03: the provider sends a file with only the header. Every job ends OK.
cd "$(dirname "$0")/.."; D=$(date +%Y%m%d); B=/var/lib/claims-batch
bash incidents/reset.sh >/dev/null
bash scripts/make_file.sh /tmp/claims_$D.csv empty
sudo install -o batch -g batch -m 644 /tmp/claims_$D.csv $B/inbound/ && rm -f /tmp/claims_$D.csv
sudo systemctl start claims-receive
sleep 4
echo ">>> $(date +%T) Ticket (P2, finance): 'Today's paid-claims report says 0 claims. That's impossible. No alert was raised.'"
echo ">>> Follow RUNBOOK.md INC-03. (The provider will resend if you ask: bash incidents/03_provider_resend.sh)"
