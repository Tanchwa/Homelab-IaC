resource "google_project_service" "api_keys" {
  project            = data.google_client_config.current.project
  service            = "apikeys.googleapis.com"
  disable_on_destroy = true
}


resource "google_project_service" "aistudio_api" {
  project            = data.google_client_config.current.project
  service            = "generativelanguage.googleapis.com"
  disable_on_destroy = true
}

resource "google_apikeys_key" "aistudio_api" {
  project      = data.google_client_config.current.project
  name         = "gemini-api-key"
  display_name = "Gemini API Key"
  restrictions {
    api_targets {
      service = "generativelanguage.googleapis.com"
    }
  }

  depends_on = [google_project_service.api_keys]
}

import {
  to = google_apikeys_key.default_gemini
  id = "projects/268606742934/locations/global/keys/37f94e7a-627a-4640-8dd5-041f5da9eedb"
}

resource "google_apikeys_key" "default_gemini" {
  project               = "268606742934"
  name                  = "37f94e7a-627a-4640-8dd5-041f5da9eedb"
  display_name          = "Default Gemini API Key"
  service_account_email = "ais-gemini-key-b3cf570d1e89476@268606742934.iam.gserviceaccount.com"
  restrictions {
    api_targets {
      service = "generativelanguage.googleapis.com"
    }
  }
}


output "paid_api_key" {
  value     = google_apikeys_key.aistudio_api.key_string
  sensitive = true
}

output "free_tier_key" {
  value     = google_apikeys_key.default_gemini.key_string
  sensitive = true
}
