variable "project_id" {
  description = "Isolated sandbox GCP project ID for Accord scanner testing."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a valid GCP project ID: 6 to 30 characters, lowercase letters, digits and hyphens, starting with a letter and not ending with a hyphen."
  }
}

variable "region" {
  description = "GCP region."
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Single zone to keep the cluster zonal and low-cost."
  type        = string
  default     = "us-central1-a"
}

variable "cluster_name" {
  description = "Name of the deliberately misconfigured GKE cluster."
  type        = string
  default     = "accord-audit-demo-gke"
}

variable "labels" {
  description = "Labels applied to every resource that supports them, so test resources are easy to find in billing and scan reports."
  type        = map(string)
  default = {
    purpose = "scanner-test"
  }
}
