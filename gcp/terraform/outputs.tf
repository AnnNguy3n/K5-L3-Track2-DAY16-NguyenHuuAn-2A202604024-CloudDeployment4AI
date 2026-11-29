output "image_name" {
  value = local.image
}

output "secret_name" {
  value = google_secret_manager_secret.llm.secret_id
}

output "service_url" {
  value = try(google_cloud_run_v2_service.chatbot[0].uri, null)
}

output "runtime_service_account" {
  value = google_service_account.chatbot.email
}
