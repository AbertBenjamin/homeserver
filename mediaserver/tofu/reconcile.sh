#!/bin/sh
# Entrypoint for arr-config. /work (denne mappen) er read-only; provider-
# cache og state ligger i /data. -lockfile=readonly krever at
# .terraform.lock.hcl er committet (oppdater med `tofu providers lock`).
set -u

tofu init -input=false -lockfile=readonly || exit 1

while true; do
  echo "$(date -Iseconds) apply"
  tofu apply -auto-approve -input=false -compact-warnings || echo "$(date -Iseconds) apply feilet"
  sleep "${RECONCILE_INTERVAL:-900}"
done
