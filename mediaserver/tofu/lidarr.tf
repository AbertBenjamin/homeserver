# Lidarr: root-mappe, sti-mapping for slskd, navngiving og mediehåndtering.
#
# Styres IKKE herfra (fortsatt i UI-et):
#   - qBittorrent-klienten: provideren (1.13.0) klarer ikke å lese
#     nedlastingsklienter i Lidarr 3 («TorrentDownloadProtocol is not a valid
#     DownloadProtocol», devopsarr/terraform-provider-lidarr#255)
#   - Slskd-klienten og -indekseren: kommer fra Tubifarry-pluginen, og den
#     generiske lidarr_download_client kjenner ikke feltene dens
#   - Indekserne ellers: synkes fra Prowlarr (prowlarr.tf)

resource "lidarr_root_folder" "music" {
  name                    = "music"
  path                    = "/media/music"
  quality_profile_id      = 1
  metadata_profile_id     = 1
  monitor_option          = "all"
  new_item_monitor_option = "all"
  tags                    = []

  lifecycle {
    prevent_destroy = true
  }
}

# slskd kjører i gluetun sitt nettverk (172.21.0.12) og ser nedlastingene
# under /downloads; i lidarr ligger de under /media/downloads.
resource "lidarr_remote_path_mapping" "soulseek" {
  host        = "172.21.0.12"
  remote_path = "/downloads/soulseek/"
  local_path  = "/media/downloads/soulseek/"
}

resource "lidarr_naming" "this" {
  rename_tracks              = true
  replace_illegal_characters = true
  artist_folder_format       = "{Artist Name}"
  standard_track_format      = "{Album Title} ({Release Year})/{Artist Name} - {Album Title} - {track:00} - {Track Title}"
  multi_disc_track_format    = "{Album Title} ({Release Year})/{Medium Format} {medium:00}/{Artist Name} - {Album Title} - {track:00} - {Track Title}"
}

resource "lidarr_media_management" "this" {
  hardlinks_copy            = true
  import_extra_files        = false
  extra_file_extensions     = "srt"
  unmonitor_previous_tracks = false
  download_propers_repacks  = "preferAndUpgrade"
  allow_fingerprinting      = "newFiles"
  watch_library_for_changes = true
  rescan_after_refresh      = "always"
  file_date                 = "none"
  create_empty_folders      = false
  delete_empty_folders      = false
  minimum_free_space        = 100
  skip_free_space_check     = false
  recycle_bin_path          = ""
  recycle_bin_days          = 7
  set_permissions           = false
  chmod_folder              = "755"
  chown_group               = ""
}
