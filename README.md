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
