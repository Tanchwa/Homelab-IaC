resource "google_project_service" "agent_platform" {
  project            = data.google_client_config.current.project
  service            = "aiplatform.googleapis.com"
  disable_on_destroy = true
}

# Gemini Platform can be accessed with Application Default Credentials through gcloud cli.
# No api key needed
