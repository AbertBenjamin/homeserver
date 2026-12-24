# Engangs-import av lidarr-oppsettet slik det var før det ble styrt herfra.
# No-op når ressursene er i state; kan fjernes etter første apply.

import {
  to = lidarr_root_folder.music
  id = "1"
}

import {
  to = lidarr_remote_path_mapping.soulseek
  id = "1"
}

import {
  to = lidarr_naming.this
  id = "1"
}

import {
  to = lidarr_media_management.this
  id = "1"
}
