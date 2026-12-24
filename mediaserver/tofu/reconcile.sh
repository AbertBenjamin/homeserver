#!/bin/sh
# Entrypoint for arr-config. /work (denne mappen) er read-only; provider-
# cache og state ligger i /data. -lockfile=readonly krever at
# .terraform.lock.hcl er committet (oppdater med `tofu providers lock`).
set -u

# qBittorrent har ingen brukbar tofu-provider, så innstillingene i
# qbittorrent.json sendes til setPreferences hver runde (idempotent).
# Bare nøklene i fila endres; navnene er de samme som i
# /api/v2/app/preferences. Innlogging: qbittorrent slipper inn denne
# containerens faste IP uten passord (bypass_auth_subnet_whitelist) — fjernes
# den hvitlistingen i UI-et, kommer ikke arr-config inn for å legge den
# tilbake, og den må settes på nytt via localhost i qbittorrent-containeren.
apply_qbittorrent() {
  # Enkel form-koding av tegnene som ellers ville ødelagt verdien
  data="json=$(tr -d '\n' < /work/qbittorrent.json | sed 's/%/%25/g; s/&/%26/g; s/+/%2B/g; s/ /%20/g')"
  if wget -q -O /dev/null --post-data "$data" http://gluetun:8080/api/v2/app/setPreferences; then
    echo "$(date -Iseconds) qbittorrent ok"
  else
    echo "$(date -Iseconds) qbittorrent feilet"
  fi
}

tofu init -input=false -lockfile=readonly || exit 1

while true; do
  echo "$(date -Iseconds) apply"
  tofu apply -auto-approve -input=false -compact-warnings || echo "$(date -Iseconds) apply feilet"
  apply_qbittorrent
  sleep "${RECONCILE_INTERVAL:-900}"
done
