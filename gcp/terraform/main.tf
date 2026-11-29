locals {
  deploy = var.deployment != null
  labels = { course = "day16" }
  image  = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.chatbot.repository_id}/chatbot"
}

resource "google_project_service" "lab" {
  for_each = var.enable_project_services ? toset([
    "artifactregistry.googleapis.com",
    "iam.googleapis.com",
    "run.googleapis.com",
    "secretmanager.googleapis.com",
  ]) : toset([])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_artifact_registry_repository" "chatbot" {
  location      = var.region
  repository_id = var.lab_name
  format        = "DOCKER"
  labels        = local.labels

  docker_config {
    immutable_tags = true
  }

  depends_on = [google_project_service.lab]
}

resource "google_service_account" "chatbot" {
  account_id   = var.lab_name
  display_name = "Day 16 chatbot ${var.lab_name}"

  depends_on = [google_project_service.lab]
}

moved {
  from = google_secret_manager_secret.openrouter
  to   = google_secret_manager_secret.llm
}

resource "google_secret_manager_secret" "llm" {
  secret_id = coalesce(var.llm_secret_id, "${var.lab_name}-llm-api-key")
  labels    = local.labels

  replication {
    auto {}
  }

  depends_on = [google_project_service.lab]
}

resource "google_secret_manager_secret_iam_member" "runtime" {
  secret_id = google_secret_manager_secret.llm.id
  role      = "roles/secretmanager.secretAccessor"
  member    = google_service_account.chatbot.member
}

resource "google_cloud_run_v2_service" "chatbot" {
  count = local.deploy ? 1 : 0

  name                 = var.lab_name
  location             = var.region
  labels               = local.labels
  ingress              = "INGRESS_TRAFFIC_ALL"
  default_uri_disabled = false
  invoker_iam_disabled = false
  deletion_protection  = false

  template {
    service_account                  = google_service_account.chatbot.email
    timeout                          = "60s"
    max_instance_request_concurrency = 4

    scaling {
      min_instance_count = 0
      max_instance_count = 1
    }

    containers {
      image = "${local.image}@${var.deployment.image_digest}"

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
        cpu_idle = true
      }

      env {
        name  = "APP_VERSION"
        value = var.deployment.release
      }

      env {
        name  = "LLM_PROVIDER"
        value = var.llm_provider
      }

      env {
        name  = "LLM_MODEL"
        value = var.llm_model
      }

      env {
        name = "LLM_API_KEY"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.llm.secret_id
            version = var.deployment.secret_version
          }
        }
      }

      startup_probe {
        period_seconds    = 5
        timeout_seconds   = 2
        failure_threshold = 6

        http_get {
          path = "/ready"
          port = 8080
        }
      }
    }
  }

  traffic {
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
    percent = 100
  }

  depends_on = [google_secret_manager_secret_iam_member.runtime]
}

resource "google_cloud_run_v2_service_iam_member" "invoker" {
  count = local.deploy && var.invoker_member != null ? 1 : 0

  name     = google_cloud_run_v2_service.chatbot[0].name
  location = var.region
  role     = "roles/run.invoker"
  member   = var.invoker_member
}
