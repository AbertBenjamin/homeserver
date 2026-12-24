# Prowlarr: indeksere, Cloudflare-proxy (byparr) og koblingene til
# sonarr/radarr/lidarr. Prowlarr synker indekserne videre til appene, så de
# styres bare her, ikke i sonarr/radarr/lidarr.

resource "prowlarr_tag" "cloudflare" {
  label = "cloudflare"
}

# Indeksere med denne taggen går via byparr når Cloudflare-sjekk dukker opp
resource "prowlarr_indexer_proxy_flaresolverr" "byparr" {
  name            = "FlareSolverr"
  host            = "http://byparr:8191/"
  request_timeout = 60
  tags            = [prowlarr_tag.cloudflare.id]
}

resource "prowlarr_sync_profile" "standard" {
  name                      = "Standard"
  enable_rss                = true
  enable_automatic_search   = true
  enable_interactive_search = true
  minimum_seeders           = 1
}

# --- Indeksere --------------------------------------------------------------
# Legg til en ny: finn definisjonsnavnet (definitionName i
# /api/v1/indexer/schema, eller i URL-en når du legger den til i UI-et) og
# lag en oppføring her. Ekstra felt finner du i /api/v1/indexer/<id> etter
# å ha prøvd innstillingene i UI-et (de rulles tilbake innen et kvarter).

locals {
  indexer_common_fields = [
    { name = "torrentBaseSettings.preferMagnetUrl", bool_value = false },
    { name = "baseSettings.limitsUnit", number_value = 0 },
  ]

  indexers = {
    the_pirate_bay = {
      name       = "The Pirate Bay"
      definition = "thepiratebay"
      cloudflare = false
      fields = [
        { name = "apiurl", text_value = "apibay.org" },
        { name = "top100", number_value = 6 },
        { name = "uploader", text_value = "" },
      ]
    }
    bt_etree = {
      name       = "BT.etree"
      definition = "btetree"
      cloudflare = true
      fields = [
        { name = "sort", number_value = 0 },
      ]
    }
    uindex = {
      name       = "Uindex"
      definition = "uindex"
      cloudflare = true
      fields     = []
    }
    internet_archive = {
      name       = "Internet Archive"
      definition = "internetarchive"
      cloudflare = true
      fields = [
        { name = "noMagnet", bool_value = false },
        { name = "titleOnly", bool_value = true },
        { name = "sort", number_value = 2 },
        { name = "type", number_value = 1 },
      ]
    }
    x1337x = {
      name       = "1337x"
      definition = "1337x"
      cloudflare = true
      fields = [
        { name = "disablesort", bool_value = false },
        { name = "fallbackdownloadlink", number_value = 0 },
        { name = "primarydownloadlink", number_value = 1 },
        { name = "sort", number_value = 2 },
        { name = "type", number_value = 1 },
        { name = "uploader", text_value = "" },
      ]
    }
    eztv = {
      name       = "EZTV"
      definition = "eztv"
      cloudflare = true
      fields     = []
    }
    vstorrent = {
      name       = "VSTorrent"
      definition = "vstorrent"
      cloudflare = false
      fields = [
        { name = "sort", number_value = 0 },
        { name = "type", number_value = 1 },
      ]
    }
    vst_torrentz = {
      name       = "VST Torrentz"
      definition = "vsttorrents"
      cloudflare = false
      fields     = []
    }
    torrent_downloads = {
      name       = "Torrent Downloads"
      definition = "torrentdownloads"
      cloudflare = true
      fields = [
        { name = "fallbackdownloadlink", number_value = 0 },
        { name = "primarydownloadlink", number_value = 1 },
      ]
    }
    plugintorrent = {
      name       = "plugintorrent"
      definition = "plugintorrent"
      cloudflare = false
      fields = [
        { name = "sort", number_value = 0 },
        { name = "type", number_value = 1 },
      ]
    }
    pandacd = {
      name       = "PandaCD"
      definition = "pandacd"
      cloudflare = false
      fields     = []
    }
  }
}

resource "prowlarr_indexer" "this" {
  for_each = local.indexers

  name            = each.value.name
  implementation  = "Cardigann"
  config_contract = "CardigannSettings"
  protocol        = "torrent"
  enable          = true
  priority        = 25
  redirect        = false
  app_profile_id  = prowlarr_sync_profile.standard.id
  tags            = each.value.cloudflare ? [prowlarr_tag.cloudflare.id] : []

  fields = concat(
    local.indexer_common_fields,
    [{ name = "definitionFile", text_value = each.value.definition }],
    each.value.fields,
  )
}

# --- Apper (Prowlarr synker indekserne hit) ---------------------------------
# Prowlarr returnerer api_key maskert (********), så uten ignore_changes ville
# tofu sendt nøkkelen på nytt hver runde. api_key brukes derfor bare når
# koblingen opprettes: bytter du en nøkkel i .env, oppdater den også i
# Prowlarr-UI-et (Settings → Apps) — det blir ikke rullet tilbake.

resource "prowlarr_application_sonarr" "sonarr" {
  name                  = "Sonarr"
  sync_level            = "fullSync"
  base_url              = "http://sonarr:8989"
  prowlarr_url          = "http://prowlarr:9696"
  api_key               = var.sonarr_api_key
  sync_categories       = [5000, 5010, 5020, 5030, 5040, 5045, 5050, 5090]
  anime_sync_categories = [5070]
  tags                  = []

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [api_key] # se kommentar over
  }
}

resource "prowlarr_application_radarr" "radarr" {
  name            = "Radarr"
  sync_level      = "fullSync"
  base_url        = "http://radarr:7878"
  prowlarr_url    = "http://prowlarr:9696"
  api_key         = var.radarr_api_key
  sync_categories = [2000, 2010, 2020, 2030, 2040, 2045, 2050, 2060, 2070, 2080, 2090]
  tags            = []

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [api_key] # se kommentar over
  }
}

resource "prowlarr_application_lidarr" "lidarr" {
  name            = "Lidarr"
  sync_level      = "fullSync"
  base_url        = "http://lidarr:8686"
  prowlarr_url    = "http://prowlarr:9696"
  api_key         = var.lidarr_api_key
  sync_categories = [3000, 3010, 3030, 3040, 3050, 3060]
  tags            = []

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [api_key] # se kommentar over
  }
}
