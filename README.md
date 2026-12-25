# Golden Owl DevOps Internship — Solution

End-to-end containerized deployment, CI/CD automation, and Terraform IaC on Google Cloud Platform (GCP) for the [Golden Owl DevOps Internship Technical Test](https://github.com/charlie-goldenowl/goldenowl-devops-internship-challenge).

## Submission Summary

| Deliverable | Value |
| --- | --- |
| **Live URL (HTTPS)** | https://dang-nguyen-goldenowl.com |
| **Final Docker Image Size** | **61.9 MB** compressed (`docker images`) / **181.8 MB** uncompressed (`linux/amd64`, `node:22-alpine3.23`) |
| **Cloud Provider & IaC** | Google Cloud Platform — 100% provisioned with Terraform (`terraform/`) |
| **CI/CD & Security** | GitHub Actions, Trivy secret & image scans, keyless WIF OIDC, automatic rollback |
| **Visual Flow Diagram** | See [Visual Flow Diagram](#visual-flow-diagram) below |

---

## Visual Flow Diagram

> Manually created diagram covering both the CI/CD pipeline and the deployed GCP infrastructure (no AI generation).

*Pending final hand-drawn diagram image (e.g. `diagrams/architecture-and-cicd.png`).*

---

## Architecture Overview (GCP)

All cloud resources are defined in [`terraform/`](./terraform) with least-privilege IAM and zero static service account keys:

| Layer | Implementation |
| --- | --- |
| **DNS** | Cloud DNS (`A` record pointing `dang-nguyen-goldenowl.com` to the static Load Balancer IP) |
| **Load Balancer & HTTPS** | Global External Application Load Balancer (`EXTERNAL_MANAGED`), static global IPv4, Google-managed SSL certificate, `MODERN` TLS 1.2+ policy, HTTP `:80` → HTTPS `301` redirect |
| **Compute & Auto Scaling** | Cloud Run v2 (`asia-southeast1`) behind a Serverless NEG, `INGRESS_TRAFFIC_INTERNAL_LOAD_BALANCER` (blocks direct `*.run.app` access), `min_instances = 1`, `max_instances = 5`, `max_concurrency = 20`, HTTP startup probe on `/` |
| **Container Registry** | Artifact Registry Docker repository (`asia-southeast1`) with automated cleanup policy (keep 10 most recent versions, delete versions older than 7 days) |
| **IAM & CI/CD Auth** | Dedicated zero-role Runtime SA; Deployer SA scoped strictly to `roles/artifactregistry.writer` (repo), `roles/run.developer` (service), and `roles/iam.serviceAccountUser` (runtime SA); Workload Identity Federation (OIDC) locked to this repository and `master` CD workflow |

---

## Docker Image Optimization

Built with [`Dockerfile`](./Dockerfile) and strict allowlist [`.dockerignore`](./.dockerignore):

- **Base image:** `node:22-alpine3.23` (`linux/amd64`)
- **Multi-stage build (`deps` → `runner`):** installs production dependencies with `npm ci --omit=dev --ignore-scripts` and BuildKit npm cache mount, copying only `node_modules` and runtime source into the final stage
- **Clean production dependencies:** moved misplaced dev tools (`nodemon`, `eslint-plugin-jest`) to `devDependencies` without altering package versions, reducing installed production packages from `476` to `65` (`4.2 MB`)
- **Security hardening:** runs as non-root `USER node` (UID `1000`), root-owned read-only `/app`, built-in `HEALTHCHECK` using Node 22 native `fetch`
- **Final image size (`linux/amd64`):** **61.9 MB** compressed (`docker images`) / **181.8 MB** uncompressed (layer sum)

---

## CI/CD Pipeline (GitHub Actions)

### Continuous Integration — [`.github/workflows/ci.yml`](./.github/workflows/ci.yml)
Triggers automatically on `push` to feature branches (and `master`) and `pull_request` to `master`:
1. **Secret Scan & Path Detection:** blocking Trivy secret scan on every run + 3-group changed-path detection (`src/`, Docker/CI, docs)
2. **Lint & Unit Tests:** runs `npm ci`, `npm run lint:check`, and `npm test` (Node 22) when `src/` or workflow files change
3. **Docker Build, Smoke Test & Trivy Scan:** builds the Docker image, verifies HTTP `200` on container port `8080`, and runs Trivy image vulnerability scanning (`HIGH,CRITICAL`, `--ignore-unfixed`)

### Continuous Deployment — `.github/workflows/cd.yml`
Triggers on `push` / merge to `master` (and manual `workflow_dispatch`):
1. Authenticates to GCP via **Workload Identity Federation (keyless OIDC)**
2. Builds and pushes the `linux/amd64` image to **Artifact Registry** and captures the immutable `@sha256` digest
3. Deploys the exact digest to **Cloud Run**, runs a post-deploy HTTPS smoke test against `https://dang-nguyen-goldenowl.com` verifying HTTP `200` and `{"message":"Welcome warriors to Golden Owl!"}`
4. **Automatic Rollback:** if deployment or verification fails, automatically shifts 100% traffic back to the previous healthy Cloud Run revision

---

## Provisioning Infrastructure (Terraform)

### Prerequisites
- A GCP Project with Billing enabled
- An authoritative Cloud DNS Public Managed Zone for your domain
- Local `terraform` (`>= 1.9, < 2.0`) and `gcloud` authenticated via ADC (`gcloud auth application-default login`)

### Deploy
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Fill in project_id, domain_name, dns_managed_zone_name, and github_repo

terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Required GitHub Actions repository variables are printed via `terraform output` (`artifact_registry_url`, `cloud_run_service_name`, `wif_provider_name`, `deploy_service_account_email`, `app_https_url`).

---

## Running the Node.js Application Locally

```bash
cd src
npm ci
npm test
npm start
```

Verify locally:
```bash
curl http://localhost:3000
# {"message":"Welcome warriors to Golden Owl!"}
```
