# Containernavn på net-media. API-nøklene kommer fra sops-.env via doco-cd
# som TF_VAR_* (se arr-config i ../docker-compose.yml).

variable "prowlarr_api_key" {
  type      = string
  sensitive = true
}

variable "sonarr_api_key" {
  type      = string
  sensitive = true
}

variable "radarr_api_key" {
  type      = string
  sensitive = true
}

provider "prowlarr" {
  url     = "http://prowlarr:9696"
  api_key = var.prowlarr_api_key
}

provider "sonarr" {
  url     = "http://sonarr:8989"
  api_key = var.sonarr_api_key
}

provider "radarr" {
  url     = "http://radarr:7878"
  api_key = var.radarr_api_key
}

provider "lidarr" {
  url     = "http://lidarr:8686"
  api_key = var.lidarr_api_key
}

variable "lidarr_api_key" {
  type      = string
  sensitive = true
}
