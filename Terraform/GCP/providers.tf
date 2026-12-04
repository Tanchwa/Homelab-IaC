terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project              = "core-project-516603"
  billing_project      = "core-project-516603"
  user_project_override = true
  region               = "us-central1"
  zone                 = "us-central1-f"
}
