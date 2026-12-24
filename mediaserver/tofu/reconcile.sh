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

# Seerr: seerr.json er ønsket tilstand for sonarr-/radarr-serverne (matchet
# på navn) og jellyfin-tilkoblingen. Sammenligner først og oppdaterer bare
# ved avvik; felt som ikke står i fila (f.eks. jellyfin-bibliotekene og
# jellyfin sin API-nøkkel) beholdes. Servere som mangler i seerr opprettes.
# Seerr avviser skrivebeskyttede felt: id (sonarr/radarr), name og libraries
# (jellyfin) fjernes fra det som sendes.
apply_seerr() {
  if ! command -v jq >/dev/null || ! command -v curl >/dev/null; then
    echo "$(date -Iseconds) seerr hoppet over (mangler jq/curl)"
    return
  fi
  c="curl -sf -m 30 -H X-Api-Key:$SEERR_API_KEY -H Content-Type:application/json"
  u=http://seerr:5055/api/v1/settings
  status=uendret

  for t in sonarr radarr; do
    if [ $t = sonarr ]; then k=$TF_VAR_sonarr_api_key; else k=$TF_VAR_radarr_api_key; fi
    cur=$($c $u/$t) || { echo "$(date -Iseconds) seerr feilet (lesing $t)"; return; }
    # Én linje per server som må opprettes eller oppdateres: "<id|ny> <json>"
    todo=$(jq -c --arg k "$k" --arg t $t --argjson cur "$cur" '.[$t][] as $d
      | ([$cur[] | select(.name == $d.name)] | first) as $c
      | if $c == null then "ny \($d + {apiKey: $k} | tojson)"
        elif ([$d | to_entries[] | $c[.key] == .value] | all) and $c.apiKey == $k then empty
        else "\($c.id) \($c + $d + {apiKey: $k} | del(.id) | tojson)" end' /work/seerr.json | jq -r .)
    [ -z "$todo" ] && continue
    echo "$todo" | while read -r id body; do
      if [ "$id" = ny ]; then
        $c -X POST -d "$body" $u/$t >/dev/null || echo "$(date -Iseconds) seerr feilet (opprett $t)"
      else
        $c -X PUT -d "$body" $u/$t/$id >/dev/null || echo "$(date -Iseconds) seerr feilet (oppdater $t $id)"
      fi
    done
    status=oppdatert
  done

  cur=$($c $u/jellyfin) || { echo "$(date -Iseconds) seerr feilet (lesing jellyfin)"; return; }
  body=$(jq -c --argjson cur "$cur" '.jellyfin as $d
    | if ([$d | to_entries[] | $cur[.key] == .value] | all) then empty else $cur + $d | del(.name, .libraries) end' /work/seerr.json)
  if [ -n "$body" ]; then
    $c -X POST -d "$body" $u/jellyfin >/dev/null || echo "$(date -Iseconds) seerr feilet (oppdater jellyfin)"
    status=oppdatert
  fi
  echo "$(date -Iseconds) seerr $status"
}

# jq (bazarr, seerr) og curl (seerr trenger PUT) finnes ikke i imaget
apk add --no-cache -q jq curl || echo "kunne ikke installere jq/curl"

tofu init -input=false -lockfile=readonly || exit 1

while true; do
  echo "$(date -Iseconds) apply"
  tofu apply -auto-approve -input=false -compact-warnings || echo "$(date -Iseconds) apply feilet"
  apply_qbittorrent
  apply_bazarr
  apply_seerr
  sleep "${RECONCILE_INTERVAL:-900}"
done
