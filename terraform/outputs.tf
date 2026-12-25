output "app_https_url" {
  description = "Public HTTPS URL behind the Load Balancer (active once DNS and Managed SSL finish provisioning)."
  value       = "https://${var.domain_name}"
}

output "load_balancer_ip" {
  description = "Static global IPv4 address of the External Application Load Balancer."
  value       = google_compute_global_address.lb_ip.address
}

output "artifact_registry_url" {
  description = "Artifact Registry Docker repository URL (GitHub var GCP_REGISTRY)."
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.app.repository_id}"
}

output "cloud_run_service_name" {
  description = "Cloud Run v2 service name."
  value       = google_cloud_run_v2_service.app.name
}

output "wif_provider_name" {
  description = "Workload Identity Provider resource name (GitHub var GCP_WIF_PROVIDER)."
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "deploy_service_account_email" {
  description = "CI/CD Deployer Service Account email (GitHub var GCP_DEPLOY_SERVICE_ACCOUNT)."
  value       = google_service_account.deployer.email
}
