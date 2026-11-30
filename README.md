# GKE misconfiguration test bed

**This repository is deliberately insecure.** It exists to test the Accord audit scanner against known-bad GKE configuration. Do not copy anything here into a real environment.

## Rules

- Deploy only into an isolated sandbox GCP project (`project_id` has no default on purpose).
- Run `terraform destroy` as soon as the scan finishes. A running cluster costs money.
- No real credentials belong in this repo. Any secret-looking value must be an obvious fake.
- State files and `*.tfvars` are git-ignored. Keep it that way.

## Layout

| File | Purpose |
|---|---|
| `providers.tf` | Terraform and Google provider versions, provider config |
| `variables.tf` | Inputs: project, region, zone, cluster name, labels |
| `main.tf` | The GKE API, the cluster and the node pool, with each intentional misconfiguration marked `# MISCONFIG:` |
| `k8s/vulnerable-workload.yaml` | Insecure workload for Kubescape: `cluster-admin` bound to the default service account, and a privileged pod with host networking, host PID, root user and a hardcoded fake password |
| `outputs.tf` | Cluster name, location, endpoint and a `get-credentials` command |

Grep for `MISCONFIG` to get the list of planted findings the scanner should catch. Settings left out on purpose (private cluster, authorized networks, Workload Identity) are listed under `INTENTIONALLY OMITTED` in `main.tf`.

## Usage

```bash
terraform init
terraform plan -var project_id=<sandbox-project-id>
```

After the first `terraform init`, commit the generated `.terraform.lock.hcl` so every run uses the same provider build.

To deploy the test workload after the cluster is up:

```bash
$(terraform output -raw get_credentials_cmd)
kubectl apply -f k8s/vulnerable-workload.yaml
```

The pod runs privileged with cluster-admin on a cluster with a public control plane, so it is a real exposure while it runs. Scan, then `terraform destroy`.

## Test results

First run: Nov 30, 2026, Accord Scanner (Prowler and Kubescape, NSA framework) against a zonal Standard cluster built from this repo, with `k8s/vulnerable-workload.yaml` applied. The scan completed with no failed scans. Results are judged by whether each planted setting showed up in the findings.

Two settings were dropped from the plan because Google no longer allows them for new GKE customers: running with no release channel, and disabling node auto-upgrade (which needs no release channel). `main.tf` now uses the `REGULAR` channel with auto-upgrade on.

| Planted setting | Result | Reported by |
|---|---|---|
| Default VPC network | Caught | Prowler `compute_network_default_in_use` |
| Nodes with public IPs | Caught | Prowler `compute_instance_public_ip` |
| Default Compute Engine service account | Caught | Prowler `gke_cluster_no_default_service_account` (the `cloud-platform` scope is not flagged separately) |
| Shielded VM and Integrity Monitoring off | Caught | Prowler `compute_instance_shielded_vm_enabled` (Secure Boot is not flagged separately) |
| Secrets encryption in etcd off | Caught | Kubescape C-0066 |
| Logging and monitoring off | Probably caught | Kubescape C-0067 (audit logs) |
| Network policy off | Caught at workload level | Kubescape C-0030, C-0054 |
| Auto-repair off | Probably caught | Prowler `compute_instance_group_autohealing_enabled` |
| Privileged pod, host network and PID | Caught | Kubescape C-0057, C-0038, C-0041 |
| `cluster-admin` on the default service account | Caught | Kubescape C-0035 |
| Legacy ABAC | **Missed** | |
| Binary Authorization disabled | **Missed** | |
| Service external IPs allowed | **Missed** | |
| Public control plane open to 0.0.0.0/0 | **Missed** | |
| Workload Identity off | **Missed** | |
| Ubuntu node image (not COS) | **Missed** | |
| Raw GCE metadata server and legacy endpoints | **Missed** | |

Why the misses: Kubescape ran only its NSA framework, which checks workloads and not cluster settings, and Prowler reported a single GKE-specific check. The scan also returned 323 Kubescape findings, of which only 12 concerned the sample workload; the rest came from GKE's own system components.
