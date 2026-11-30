# Enable the GKE API if not already active in the sandbox project
resource "google_project_service" "container" {
  project            = var.project_id
  service            = "container.googleapis.com"
  disable_on_destroy = false
}

resource "google_container_cluster" "vulnerable_gke" {
  name     = var.cluster_name
  location = var.zone

  resource_labels = var.labels

  # Required in google provider v5+ to allow clean terraform destroy
  deletion_protection = false

  # Manage the node pool separately to configure weak node settings cleanly
  remove_default_node_pool = true
  initial_node_count       = 1

  # MISCONFIG: Deployed on the default VPC network
  network    = "default"
  subnetwork = "default"

  # MISCONFIG: Legacy ABAC enabled (Standard clusters only)
  enable_legacy_abac = true

  # MISCONFIG: Shielded GKE Nodes disabled at cluster level
  enable_shielded_nodes = false

  # MISCONFIG: Cloud Logging and Cloud Monitoring completely disabled
  logging_service    = "none"
  monitoring_service = "none"

  # CHANGED: new GKE customers can no longer opt out of release channels (the API
  # returns 400), so "no release channel" is no longer a plantable finding.
  release_channel {
    channel = "REGULAR"
  }

  # MISCONFIG: Binary Authorization disabled (uses modern evaluation_mode attribute)
  binary_authorization {
    evaluation_mode = "DISABLED"
  }

  # MISCONFIG: Network Policy disabled on nodes and control plane addon
  network_policy {
    enabled = false
  }

  addons_config {
    network_policy_config {
      disabled = true
    }
  }

  # MISCONFIG: Allows Services to claim arbitrary external IPs
  service_external_ips_config {
    enabled = true
  }

  # MISCONFIG: No CMEK application-layer secrets encryption in etcd
  database_encryption {
    state = "DECRYPTED"
  }

  # INTENTIONALLY OMITTED FOR ADDITIONAL FINDINGS:
  # - private_cluster_config            -> Public nodes & public control plane endpoint
  # - master_authorized_networks_config -> Control plane open to 0.0.0.0/0
  # - workload_identity_config          -> Workload Identity disabled

  depends_on = [google_project_service.container]
}

resource "google_container_node_pool" "vulnerable_nodes" {
  name       = "vulnerable-node-pool"
  location   = var.zone
  cluster    = google_container_cluster.vulnerable_gke.name
  node_count = 1

  # MISCONFIG: Auto-repair disabled. Auto-upgrade must stay on: node pools on a
  # release channel cannot disable it.
  management {
    auto_repair  = false
    auto_upgrade = true
  }

  node_config {
    machine_type = "e2-medium"
    disk_size_gb = 30
    disk_type    = "pd-standard"

    labels = var.labels

    # MISCONFIG: Non-COS node image (fails CIS 5.5.1 Container-Optimized OS check)
    image_type = "UBUNTU_CONTAINERD"

    # MISCONFIG: Default Compute Engine SA (service_account omitted) + full cloud-platform scope
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    # MISCONFIG: Secure Boot and Integrity Monitoring disabled
    shielded_instance_config {
      enable_secure_boot          = false
      enable_integrity_monitoring = false
    }

    # MISCONFIG: Exposes raw GCE metadata server to pods instead of GKE Metadata Server
    workload_metadata_config {
      mode = "GCE_METADATA"
    }

    # MISCONFIG: Legacy metadata endpoints left enabled
    metadata = {
      disable-legacy-endpoints = "false"
    }
  }
}
