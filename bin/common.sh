# Shared settings for the claims batch jobs. Sourced by every job.
BASE=/var/lib/claims-batch
INBOUND=$BASE/inbound          # the provider drops claims_YYYYMMDD.csv here (SFTP)
PROCESSING=$BASE/processing    # file being processed
ARCHIVE=$BASE/archive          # processed files
OUTPUT=$BASE/output            # reports for finance
STATE=$BASE/state              # locks
LEDGER=$BASE/ledger.csv        # batch_date,claim_id,amount  (one row per claim paid)
[ -f /etc/claims-batch/batch.conf ] && . /etc/claims-batch/batch.conf
BATCH_DATE=${BATCH_DATE:-$(date +%Y%m%d)}
log() { echo "$1 $2"; }        # stdout goes to the journal
