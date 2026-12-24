# Avstemmes av arr-config-containeren (se ../docker-compose.yml): doco-cd
# rekreerer den når filene her endres, og den kjører `tofu apply` ved oppstart
# og deretter hvert kvarter, så endringer gjort i web-UI-ene blir rullet
# tilbake. Endre derfor ting som styres herfra i git, ikke i appene.
#
# Hvem eier hva:
#   - tofu:      Prowlarr (indeksere, proxy, tags, apper), og i sonarr/radarr/
#                lidarr: nedlastingsklienter, root-mapper, varsler
#   - Prowlarr:  indekserne i sonarr/radarr/lidarr (synkes dit, ikke styr dem her)
#   - Recyclarr: kvalitetsprofiler og custom formats (kommer senere)

terraform {
  required_version = ">= 1.10"

  required_providers {
    prowlarr = {
      source  = "devopsarr/prowlarr"
      version = "3.2.2"
    }
    sonarr = {
      source  = "devopsarr/sonarr"
      version = "3.6.0"
    }
    radarr = {
      source  = "devopsarr/radarr"
      version = "2.6.0"
    }
    lidarr = {
      source  = "devopsarr/lidarr"
      version = "1.13.0"
    }
  }

  # State ligger på serveren (/opt/homeserver/arr-config), montert på /data
  backend "local" {
    path = "/data/terraform.tfstate"
  }
}
