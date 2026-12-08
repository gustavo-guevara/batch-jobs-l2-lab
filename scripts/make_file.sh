#!/usr/bin/env bash
# Generate a provider file:  make_file.sh <dest file> [normal|bad|empty]
#   normal = header + 1000 claims, bad = line 602 has amount N/A, empty = header only
dest=$1; mode=${2:-normal}
{
  echo "claim_id,member_id,amount"
  if [ "$mode" != empty ]; then
    for i in $(seq 1 1000); do
      amt=$(printf '%d.%02d' $(( (i * 37) % 900 + 20 )) $(( (i * 13) % 100 )))
      [ "$mode" = bad ] && [ "$i" -eq 601 ] && amt="N/A"
      echo "C$(( 7000000 + i )),M$(( 300000 + (i * 7919) % 50000 )),$amt"
    done
  fi
} > "$dest"
