# Engangs-import av Prowlarr-oppsettet slik det var før det ble styrt herfra.
# Import-blokker er trygge å la stå: når ressursen finnes i state, gjør de
# ingenting. Kan fjernes når som helst etter første vellykkede apply.

import {
  to = prowlarr_tag.cloudflare
  id = "2"
}

import {
  to = prowlarr_indexer_proxy_flaresolverr.byparr
  id = "1"
}

import {
  to = prowlarr_sync_profile.standard
  id = "1"
}

import {
  to = prowlarr_application_radarr.radarr
  id = "1"
}

import {
  to = prowlarr_application_sonarr.sonarr
  id = "2"
}

import {
  to = prowlarr_application_lidarr.lidarr
  id = "3"
}

import {
  to = prowlarr_indexer.this["the_pirate_bay"]
  id = "1"
}

import {
  to = prowlarr_indexer.this["bt_etree"]
  id = "2"
}

import {
  to = prowlarr_indexer.this["uindex"]
  id = "3"
}

import {
  to = prowlarr_indexer.this["internet_archive"]
  id = "4"
}

import {
  to = prowlarr_indexer.this["x1337x"]
  id = "5"
}

import {
  to = prowlarr_indexer.this["eztv"]
  id = "6"
}

import {
  to = prowlarr_indexer.this["vstorrent"]
  id = "7"
}

import {
  to = prowlarr_indexer.this["vst_torrentz"]
  id = "8"
}

import {
  to = prowlarr_indexer.this["torrent_downloads"]
  id = "9"
}

import {
  to = prowlarr_indexer.this["plugintorrent"]
  id = "10"
}

import {
  to = prowlarr_indexer.this["pandacd"]
  id = "11"
}
