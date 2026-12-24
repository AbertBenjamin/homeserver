# Engangs-import av sonarr/radarr-oppsettet slik det var før det ble styrt
# herfra. No-op når ressursene er i state; kan fjernes etter første apply.

import {
  to = sonarr_download_client_qbittorrent.qbittorrent
  id = "1"
}

import {
  to = sonarr_root_folder.tv
  id = "1"
}

import {
  to = sonarr_naming.this
  id = "1"
}

import {
  to = sonarr_media_management.this
  id = "1"
}

import {
  to = radarr_download_client_qbittorrent.qbittorrent
  id = "1"
}

import {
  to = radarr_root_folder.movies
  id = "2"
}

import {
  to = radarr_naming.this
  id = "1"
}

import {
  to = radarr_media_management.this
  id = "1"
}
