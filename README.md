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

The cluster and its intentional misconfigurations are not written yet.

## Usage

```bash
terraform init
terraform plan -var project_id=<sandbox-project-id>
```

After the first `terraform init`, commit the generated `.terraform.lock.hcl` so every run uses the same provider build.
