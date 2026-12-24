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

# Bazarr: bazarr.json er ønsket tilstand. I motsetning til qbittorrent må vi
# sammenligne først — Bazarr kobler fra og til sonarr/radarr (SignalR) ved
# hver lagring, også når ingenting er endret. Bare nøklene i fila styres;
# OpenSubtitles-brukernavn/-passord settes i UI-et. sonarr/radarr-nøklene
# fylles inn fra miljøet.
apply_bazarr() {
  if ! command -v jq >/dev/null; then
    echo "$(date -Iseconds) bazarr hoppet over (mangler jq)"
    return
  fi
  h="X-API-KEY: $BAZARR_API_KEY"
  u=http://bazarr:6767/api/system
  want=$(jq --arg s "$TF_VAR_sonarr_api_key" --arg r "$TF_VAR_radarr_api_key" \
    '.settings.sonarr.apikey = $s | .settings.radarr.apikey = $r' /work/bazarr.json) &&
    settings=$(wget -qO- --header "$h" $u/settings) &&
    langs=$(wget -qO- --header "$h" $u/languages) &&
    profiles=$(wget -qO- --header "$h" $u/languages/profiles) || {
    echo "$(date -Iseconds) bazarr feilet (lesing)"
    return
  }

  same=$(jq -n --argjson w "$want" --argjson s "$settings" --argjson l "$langs" --argjson p "$profiles" '
    ([$w.settings | to_entries[] | .key as $sec | .value | to_entries[]
      | $s[$sec][.key] == .value] | all)
    and (([$l[] | select(.enabled) | .code2] | sort) == ($w.languages_enabled | sort))
    and ($p == $w.profiles)')
  if [ "$same" = true ]; then
    echo "$(date -Iseconds) bazarr uendret"
    return
  fi

  body=$(jq -rn --argjson w "$want" '[
    ($w.settings | to_entries[] | .key as $sec | .value | to_entries[] | .key as $k
      | (.value | if type == "array" then .[] else . end)
      | "settings-\($sec)-\($k)=\(tostring | @uri)"),
    ($w.languages_enabled[] | "languages-enabled=\(@uri)"),
    "languages-profiles=\($w.profiles | tojson | @uri)"
  ] | join("&")')
  if wget -q -O /dev/null --header "$h" --post-data "$body" $u/settings; then
    echo "$(date -Iseconds) bazarr oppdatert"
  else
    echo "$(date -Iseconds) bazarr feilet (lagring)"
  fi
}

# jq trengs for bazarr; imaget har det ikke
apk add --no-cache -q jq || echo "kunne ikke installere jq"

tofu init -input=false -lockfile=readonly || exit 1

while true; do
  echo "$(date -Iseconds) apply"
  tofu apply -auto-approve -input=false -compact-warnings || echo "$(date -Iseconds) apply feilet"
  apply_qbittorrent
  apply_bazarr
  sleep "${RECONCILE_INTERVAL:-900}"
done
