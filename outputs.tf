output "cluster_name" {
  description = "Name of the GKE cluster."
  value       = google_container_cluster.vulnerable_gke.name
}

output "cluster_location" {
  description = "Zone the cluster runs in."
  value       = google_container_cluster.vulnerable_gke.location
}

output "control_plane_endpoint" {
  description = "Public control plane endpoint (open on purpose)."
  value       = google_container_cluster.vulnerable_gke.endpoint
}

output "get_credentials_cmd" {
  description = "Command to fetch kubectl credentials for the cluster."
  value       = "gcloud container clusters get-credentials ${google_container_cluster.vulnerable_gke.name} --zone ${var.zone} --project ${var.project_id}"
}
