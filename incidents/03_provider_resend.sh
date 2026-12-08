#!/usr/bin/env bash
# INC-03, part 2: you called the provider, they resend the full file.
cd "$(dirname "$0")/.."; D=$(date +%Y%m%d)
bash scripts/make_file.sh /tmp/claims_$D.csv normal
sudo install -o batch -g batch -m 644 /tmp/claims_$D.csv /var/lib/claims-batch/inbound/ && rm -f /tmp/claims_$D.csv
echo ">>> $(date +%T) Provider: 'Sorry, our export failed. Full file re-sent to inbound/.'"
