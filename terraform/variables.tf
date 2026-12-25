variable "project_id" {
  description = "Dedicated GCP Project ID for this deployment."
  type        = string
}

variable "region" {
  description = "GCP region for Cloud Run and Artifact Registry."
  type        = string
  default     = "asia-southeast1"
}

variable "app_name" {
  description = "Base name for application resources."
  type        = string
  default     = "goldenowl-app"
}

variable "domain_name" {
  description = "Public hostname served by the HTTPS Load Balancer (without trailing dot)."
  type        = string
}

variable "dns_managed_zone_name" {
  description = "Existing Cloud DNS managed zone name authoritative for domain_name."
  type        = string
}

variable "github_repo" {
  description = "GitHub repository in 'owner/repo' format allowed to deploy via WIF."
  type        = string
}

variable "github_deploy_branch" {
  description = "Git branch allowed to authenticate via Workload Identity Federation."
  type        = string
  default     = "master"
}

variable "wif_pool_id" {
  description = "Workload Identity Pool ID (override if recreating within GCP's 30-day soft-delete window)."
  type        = string
  default     = "goldenowl-gh-pool"
}

variable "container_image" {
  description = "Initial bootstrap image for Cloud Run; subsequent deploys are managed by GitHub Actions CD."
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "min_instances" {
  description = "Minimum warm Cloud Run instances per revision."
  type        = number
  default     = 1
}

variable "max_instances" {
  description = "Maximum Cloud Run instances per revision."
  type        = number
  default     = 5
}

variable "max_concurrency" {
  description = "Maximum concurrent requests handled by each Cloud Run instance."
  type        = number
  default     = 20
}
