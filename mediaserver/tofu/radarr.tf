# Radarr: nedlastingsklient, root-mappe, navngiving og mediehåndtering.
# Indeksere synkes fra Prowlarr (prowlarr.tf), kvalitetsprofiler styres ikke
# herfra, og taggen «1-admin» eies av Seerr.

resource "radarr_download_client_qbittorrent" "qbittorrent" {
  name     = "qBittorrent"
  enable   = true
  priority = 1
  tags     = []

  host     = "gluetun"
  port     = 8080
  use_ssl  = false
  username = "admin"
  # Passordet settes i UI-et og ignoreres her: Radarr returnerer det maskert,
  # og beholder det lagrede når det maskerte sendes tilbake ved oppdatering.

  movie_category             = "radarr"
  recent_movie_priority      = 0
  older_movie_priority       = 0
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

resource "radarr_root_folder" "movies" {
  path = "/media/movies"

  lifecycle {
    prevent_destroy = true
  }
}

resource "radarr_naming" "this" {
  rename_movies              = false
  replace_illegal_characters = true
  colon_replacement_format   = "smart"
  standard_movie_format      = "{Movie Title} ({Release Year}) {Quality Full}"
  movie_folder_format        = "{Movie Title} ({Release Year})"
}

resource "radarr_media_management" "this" {
  copy_using_hardlinks                        = true
  import_extra_files                          = false
  extra_file_extensions                       = "srt"
  auto_unmonitor_previously_downloaded_movies = false
  download_propers_and_repacks                = "preferAndUpgrade"
  enable_media_info                           = true
  rescan_after_refresh                        = "always"
  file_date                                   = "none"
  auto_rename_folders                         = false
  paths_default_static                        = false
  create_empty_movie_folders                  = false
  delete_empty_folders                        = false
  minimum_free_space_when_importing           = 100
  skip_free_space_check_when_importing        = false
  recycle_bin                                 = "/media/.recycle/movies" # erstattede filer, slettes etter recycle_bin_cleanup_days
  recycle_bin_cleanup_days                    = 7
  set_permissions_linux                       = false
  chmod_folder                                = "755"
  chown_group                                 = ""
  use_script_import                           = false
  script_import_path                          = ""
}
