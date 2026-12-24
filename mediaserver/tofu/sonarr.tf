# Sonarr: nedlastingsklient, root-mappe, navngiving og mediehåndtering.
# Indeksere synkes fra Prowlarr (prowlarr.tf), kvalitetsprofiler styres ikke
# herfra, og taggen «1-admin» eies av Seerr.

resource "sonarr_download_client_qbittorrent" "qbittorrent" {
  name     = "qBittorrent"
  enable   = true
  priority = 1
  tags     = []

  host     = "gluetun"
  port     = 8080
  use_ssl  = false
  username = "admin"
  # Passordet settes i UI-et og ignoreres her: Sonarr returnerer det maskert,
  # og beholder det lagrede når det maskerte sendes tilbake ved oppdatering.

  tv_category                = "tv-sonarr"
  recent_tv_priority         = 0
  older_tv_priority          = 0
  initial_state              = 0
  sequential_order           = false
  first_and_last             = false
  remove_completed_downloads = true
  remove_failed_downloads    = true

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [password]
  }
}

resource "sonarr_root_folder" "tv" {
  path = "/media/tv"

  lifecycle {
    prevent_destroy = true
  }
}

resource "sonarr_naming" "this" {
  rename_episodes            = false
  replace_illegal_characters = true
  colon_replacement_format   = 4
  multi_episode_style        = 5
  standard_episode_format    = "{Series Title} - S{season:00}E{episode:00} - {Episode Title} {Quality Full}"
  daily_episode_format       = "{Series Title} - {Air-Date} - {Episode Title} {Quality Full}"
  anime_episode_format       = "{Series Title} - S{season:00}E{episode:00} - {Episode Title} {Quality Full}"
  series_folder_format       = "{Series Title}"
  season_folder_format       = "Season {season}"
  specials_folder_format     = "Specials"
}

resource "sonarr_media_management" "this" {
  hardlinks_copy              = true
  import_extra_files          = false
  extra_file_extensions       = "srt"
  episode_title_required      = "always"
  unmonitor_previous_episodes = false
  download_propers_repacks    = "preferAndUpgrade"
  enable_media_info           = true
  rescan_after_refresh        = "always"
  file_date                   = "none"
  create_empty_folders        = false
  delete_empty_folders        = false
  minimum_free_space          = 100
  skip_free_space_check       = false
  recycle_bin_path            = "/media/.recycle/tv" # erstattede filer, slettes etter recycle_bin_days
  recycle_bin_days            = 7
  set_permissions             = false
  chmod_folder                = "755"
  chown_group                 = ""
}
