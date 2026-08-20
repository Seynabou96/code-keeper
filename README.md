# 🚀 Code Keeper — CI/CD Pipeline for Microservices on AWS

> Complete DevOps pipeline: GitLab CE deployed via Ansible on a Vagrant VM, CI/CD pipelines for 3 microservices + 1 infrastructure repository, deployed on AWS ECS (staging & production) using Terraform.

---

## 📋 Table of Contents

- [Architecture Overview](#architecture-overview)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Setup Guide](#setup-guide)
- [Pipelines Description](#pipelines-description)
- [Security & Cybersecurity](#security--cybersecurity)
- [Technical Decisions](#technical-decisions)
- [Audit Commands](#audit-commands)
- [Troubleshooting](#troubleshooting)

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                        LOCAL MACHINE                            │
│                                                                 │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │              Vagrant VM (Ubuntu 22.04)                  │   │
│   │              192.168.56.11 | 4GB RAM | 2 CPUs           │   │
│   │                                                         │   │
│   │   ┌──────────────┐   ┌───────────────────────────────┐  │   │
│   │   │  GitLab CE   │   │       GitLab Runners          │  │   │
│   │   │  :80         │   │  shell+terraform | docker+py  │  │   │
│   │   └──────────────┘   └───────────────────────────────┘  │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│   Ansible Playbooks:                                            │
│   gitlab.yml → runners.yml → gitlab_users.yml                  │
│   → gitlab_projects.yml → push_repos.yml → protect_branches.yml│
└─────────────────────────────────────────────────────────────────┘
                              │
                    GitLab CI/CD Pipelines
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                         AWS CLOUD                               │
│                                                                 │
│   ┌──────────────────────────┐  ┌──────────────────────────┐   │
│   │    STAGING ENVIRONMENT   │  │  PRODUCTION ENVIRONMENT  │   │
│   │                          │  │                          │   │
│   │  ┌────────────────────┐  │  │  ┌────────────────────┐  │   │
│   │  │   ECS Cluster      │  │  │  │   ECS Cluster      │  │   │
│   │  │  ┌──────────────┐  │  │  │  │  ┌──────────────┐  │  │   │
│   │  │  │ api-gateway  │  │  │  │  │  │ api-gateway  │  │  │   │
│   │  │  │ inventory-app│  │  │  │  │  │ inventory-app│  │  │   │
│   │  │  │ billing-app  │  │  │  │  │  │ billing-app  │  │  │   │
│   │  │  └──────────────┘  │  │  │  │  └──────────────┘  │  │   │
│   │  └────────────────────┘  │  │  └────────────────────┘  │   │
│   │  ┌────────────────────┐  │  │  ┌────────────────────┐  │   │
│   │  │   ALB + VPC        │  │  │  │   ALB + VPC        │  │   │
│   │  │   Security Groups  │  │  │  │   Security Groups  │  │   │
│   │  └────────────────────┘  │  │  └────────────────────┘  │   │
│   └──────────────────────────┘  └──────────────────────────┘   │
│                                                                 │
│   ┌──────────────────────────────────────────────────────────┐  │
│   │  ECR: api-gateway-app | inventory-app | billing-app      │  │
│   │       inventory-database | billing-database | rabbitmq   │  │
│   └──────────────────────────────────────────────────────────┘  │
│   ┌──────────────────────────────────────────────────────────┐  │
│   │  S3: Terraform state backend (staging + production)      │  │
│   │  DynamoDB: Terraform state lock                          │  │
│   │  Secrets Manager: DB passwords, RabbitMQ credentials     │  │
│   └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

### CI/CD Flow

```
Code Push to main (protected branch only)
            │
            ▼
    ┌───────────────┐
    │     BUILD     │  pip install / compile
    └───────┬───────┘
            │
            ▼
    ┌───────────────┐
    │     TEST      │  pytest (unit + integration)
    └───────┬───────┘
            │
            ▼
    ┌───────────────┐
    │     SCAN      │  Bandit (SAST) + Trivy (image CVEs) — BLOQUANT
    └───────┬───────┘  (échec du job si finding non documenté dans .trivyignore)
            │
            ▼
    ┌───────────────┐
    │ CONTAINERIZE  │  docker build + push to ECR
    └───────┬───────┘
            │
            ▼
    ┌───────────────┐
    │  APPROVE   ✋ │  Manual gate — validate before staging
    └───────┬───────┘
            │
            ▼
    ┌───────────────┐
    │DEPLOY STAGING │  aws ecs update-service (rolling update)
    └───────┬───────┘
            │
            ▼
    ┌───────────────┐
    │   APPROVE  ✋ │  Manual gate — stakeholder review
    └───────┬───────┘
            │
            ▼
    ┌───────────────┐
    │ DEPLOY PROD   │  aws ecs update-service + ecs wait
    └───────────────┘  (zero downtime rolling update)
```

---

## Prerequisites

### Local Machine

| Tool | Version | Purpose |
|------|---------|---------|
| Vagrant | >= 2.3 | VM provisioning |
| VirtualBox | >= 6.1 | Hypervisor |
| Ansible | >= 2.14 | Configuration management |
| AWS CLI | >= 2.0 | AWS interaction |
| Git | >= 2.30 | Source control |

```bash
# Install required Ansible collection
ansible-galaxy collection install community.general
```

### AWS Requirements

- AWS account with IAM user (`gitlab-pipeline-user`) — created automatically by `scripts/create-iam-pipeline-user.sh`
- ECR repositories created via Terraform
- S3 buckets for Terraform state backend:
  - `staging-cloud-design-ssm-2026`
  - `production-cloud-design-ssm-2026`
- DynamoDB table for state locking: `terraform-state-lock`
- Secrets in AWS Secrets Manager (prefix: `cloud-design/`)

### Hardware

- Minimum **8GB RAM** on host machine (4GB allocated to VM)
- 20GB free disk space

---

## Project Structure

```
code-keeper/
├── Vagrantfile                      # VM definition (Ubuntu 22.04, 4GB RAM)
├── inventory/
│   └── hosts.yml                    # Ansible inventory
├── playbooks/
│   ├── gitlab.yml                   # Install & configure GitLab CE
│   ├── runners.yml                  # Install runners + AWS CLI v2 + Terraform
│   ├── gitlab_users.yml             # Create dev1, dev2 users
│   ├── gitlab_projects.yml          # Create 4 repos + CI/CD variables
│   ├── protect_branches.yml         # Protect main branches
│   └── push_repos.yml               # Push source code to GitLab
├── scripts/
│   ├── setup.sh                     # Guided interactive setup script
│   └── create-iam-pipeline-user.sh  # Create AWS IAM user + policy
└── srcs/
    ├── crud-master/
    │   ├── api-gateway/             # API Gateway service
    │   │   ├── app/
    │   │   ├── tests/
    │   │   └── .gitlab-ci.yml
    │   ├── billing-app/             # Billing service
    │   │   ├── app/
    │   │   ├── billing-database/
    │   │   ├── rabbitmq/
    │   │   ├── tests/
    │   │   └── .gitlab-ci.yml
    │   └── inventory-app/           # Inventory service
    │       ├── app/
    │       ├── inventory-database/
    │       ├── tests/
    │       └── .gitlab-ci.yml
    └── cloud-design-infra/
        └── cloud-design/
            ├── environments/
            │   ├── staging/         # Staging Terraform config + scripts
            │   │   └── scripts/
            │   │       └── update-dns.sh
            │   └── production/      # Production Terraform config + scripts
            │       └── scripts/
            │           └── update-dns.sh
            ├── modules/             # Reusable Terraform modules
            │   ├── alb/
            │   ├── ecs-ec2/
            │   ├── network/
            │   ├── monitoring/
            │   └── poc-nginx/       # POC pré-ALB, désactivé (commenté dans environments/*)
            ├── .trivyignore         # Exceptions documentées du scan IaC (trivy config)
            ├── Makefile             # make scan-infra
            └── .gitlab-ci.yml
```

---

## Setup Guide

### Step 0 — Create AWS IAM Pipeline User

Before starting, create the AWS IAM user that GitLab pipelines will use:

```bash
# Configure AWS CLI with admin credentials first
aws configure

# Run the IAM setup script
chmod +x scripts/create-iam-pipeline-user.sh
./scripts/create-iam-pipeline-user.sh

# Save the generated credentials — you will need them in Step 2
```

### Step 1 — Start the GitLab VM

```bash
cd code-keeper/
vagrant up
```

This automatically runs `playbooks/gitlab.yml` which:
- Installs GitLab CE
- Disables public signup, enables admin approval
- Sets CI/CD defaults (artifact expiry, max size)
- Configures private visibility and main as default branch

Wait ~10 minutes for GitLab to fully initialize. Verify at: `http://192.168.56.11`

### Step 2 — Run the Setup Script

```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

The script guides you through all steps interactively:

| Step | Action |
|------|--------|
| 1 | Auto-retrieves root password from VM |
| 2 | Prompts for GitLab Admin Token (create at GitLab UI → User Settings → Access Tokens) |
| 1b | Change root password |
| 3 | Prompts for Runner Tokens (GitLab UI → Admin → Runners → New instance runner) |
| 4 | Prompts for AWS credentials (from Step 0 output) |
| 5 | Prompts for dev1/dev2 passwords (min 12 chars) |
| 6 | Installs & registers GitLab Runners (shell+terraform + docker+python) |
| 7 | Creates GitLab users (dev1, dev2) |
| 8 | Creates 4 projects + injects CI/CD variables |
| 9 | Pushes source code to all 4 repos |
| 10 | Protects main branches on all 4 repos |

### Step 3 — Deploy Infrastructure

Trigger the `cloud-design-infra` pipeline from GitLab UI or push a change to main. The pipeline will:
1. Initialize and validate Terraform
2. Show the plan for review
3. Wait for manual approval before applying to staging
4. Wait for manual approval before applying to production
5. Run `update-dns.sh` after each apply to update DuckDNS with the new ALB DNS

### Step 4 — Deploy Applications

For each app repo (`inventory-app`, `billing-app`, `api-gateway`), push a change to main or trigger the pipeline manually. After containerization, manually approve staging and then production deployment.

---

## Pipelines Description

### Infrastructure Pipeline (`cloud-design-infra`)

```
init_staging ──► validate_staging ──┐
                                     ├──► scan_infra ──► plan_staging ──► approve_staging ✋
init_production ──► validate_production ──┘   (une seule fois)
    ──► apply_staging + update-dns.sh
         │
         └──► plan_production
                  ──► approve_production ✋ ──► apply_production + update-dns.sh
```

| Stage | Job | Description |
|-------|-----|-------------|
| `init` | `init_staging` / `init_production` | `terraform init -reconfigure` — providers + S3 backend |
| `validate` | `validate_staging` / `validate_production` | `terraform validate` + `fmt -check` |
| `scan` | `scan_infra` | **`trivy config`** — scan IaC (misconfigurations Terraform), une seule fois pour les deux environnements. **Bloquant** : un finding HIGH/CRITICAL non listé dans `.trivyignore` fait échouer le pipeline avant tout `plan`/`apply` |
| `plan` | `plan_staging` / `plan_production` | `terraform plan` — preview changes (no artifact stored) |
| `apply_staging` | `approve_staging` ✋ | Manual gate before staging |
| `apply_staging` | `apply_staging` | Fresh plan + apply + `update-dns.sh` |
| `approve_production` | `approve_production` ✋ | Manual gate — requires staging success |
| `apply_production` | `apply_production` | Fresh plan + apply + `update-dns.sh` |
| `destroy` | `destroy_staging` / `destroy_production` | Manual emergency destroy |

**Runner**: shell (Terraform 1.10.0 + AWS CLI v2 pre-installed)

> **Note**: Each `apply` job generates a fresh plan atomically just before applying — this prevents "stale plan" errors when the Terraform state has been modified by a previous partial run.

### Application CI Pipeline (all 3 app repos)

```
build ──► test ──► scan ──► containerize
```

| Stage | Tool | Description |
|-------|------|-------------|
| `build` | pip | Install dependencies, validate build |
| `test` | pytest | Unit + integration tests |
| `scan` | Bandit | SAST — Python security analysis (SQL injection, hardcoded secrets, insecure patterns). **Bloquant** : le job échoue sur tout finding, un rapport JSON reste disponible en artifact |
| `containerize` | Docker + Trivy + ECR | Build image, scan for CVEs (HIGH/CRITICAL) with `--ignorefile <service>/.trivyignore`, push to AWS ECR with retry. **Bloquant** — CVE non documentée = pipeline en échec avant push. Applique aux **6 images** (les 3 apps + `billing-database`, `inventory-database`, `rabbitmq` — ces trois dernières étaient buildées sans aucun scan jusqu'à l'audit du 2026-07-13) |

**Runner**: docker (docker-in-docker, image: `docker:24.0.5`)

### Application CD Pipeline (all 3 app repos)

```
containerize ──► approve_staging ✋ ──► deploy_staging
    ──► approve_production ✋ ──► deploy_production
```

| Stage | Description |
|-------|-------------|
| `approve_staging` | **Manual gate** — validate image before staging deployment |
| `deploy_staging` | `aws ecs update-service --force-new-deployment` on staging cluster |
| `approve_production` | **Manual gate** — validate staging before production |
| `deploy_production` | `aws ecs update-service` + `aws ecs wait services-stable` (zero downtime) |

**Runner**: docker (image: `public.ecr.aws/docker/library/python:3.11-slim`)

> **Note**: ECR Public is used instead of Docker Hub to avoid pull rate limiting on the Vagrant VM.

### Pipeline Triggers

All pipelines trigger **only on protected branch `main`**:
```yaml
rules:
  - if: '$CI_COMMIT_BRANCH == "main" && $CI_COMMIT_REF_PROTECTED == "true"'
```

Application containerize and deploy jobs additionally require file changes in the relevant directories (`app/**/*`, `billing-database/**/*`, etc.) to avoid unnecessary rebuilds.

---

## Security & Cybersecurity

### 1. Triggers Restricted to Protected Branches
All pipeline jobs use:
```yaml
rules:
  - if: '$CI_COMMIT_BRANCH == "main" && $CI_COMMIT_REF_PROTECTED == "true"'
```
Only Maintainers can push to `main`. Force push is disabled. Developers can only merge via MR.

### 2. Credentials Separated from Code
- No credentials in code, Terraform files, or Ansible playbooks
- AWS credentials injected as **masked + protected** GitLab CI/CD variables (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_ACCOUNT_ID`, `AWS_DEFAULT_REGION`)
- DB passwords and RabbitMQ credentials stored in **AWS Secrets Manager** (prefix: `cloud-design/`)
- ECS tasks retrieve secrets at runtime via IAM task execution role
- Runner tokens passed via `-e` flag at playbook execution time (never stored in files)

### 3. Least Privilege Principle
- `dev1`, `dev2` have **Developer** role — cannot push directly to main, cannot manage runners or variables
- `gitlab-pipeline-user` IAM user has scoped permissions (ECR repositories, specific S3 buckets, ECS, specific Secrets Manager paths)
- ECS task roles have only the permissions required by each service
- `gitlab-runner` system user runs with minimal OS permissions

### 4. Dependency Updates & Security Scanning
- **Bandit** runs on every pipeline and **gates it** — a finding fails the job, it doesn't just get logged (fixed 2026-07-13: the `|| true` that let every finding through regardless of severity has been removed)
- **Trivy** scans every Docker image for CVEs (HIGH and CRITICAL) before push to ECR, and **gates the pipeline** using a per-service `.trivyignore` (documented exceptions only, each with a justification and review date — no blanket bypass)
- Trivy scanning now covers **all 6 images**, not just the 3 application images — `billing-database`, `inventory-database` and `rabbitmq` were being pushed to ECR with zero scanning before this audit
- **Trivy `config`** also scans the Terraform IaC itself (`cloud-design-infra`) for misconfigurations, gated the same way, with its own documented `.trivyignore` — run via `make scan-infra` locally or as the `scan_infra` CI stage
- Docker base images use pinned versions (`docker:24.0.5`, `python:3.11-slim`)
- AWS provider pinned in Terraform (`~> 5.0`)
- Pipeline uses `public.ecr.aws` mirror for Python images — avoids Docker Hub throttling and provides faster pulls from us-east-1

### 5. Fail-closed, not fail-open
A scanner that always exits 0 regardless of what it finds isn't security — it's a checkbox. Two concrete examples from this codebase where that distinction mattered:
- **`billing-app` — `_mask_url()`**: this helper exists specifically to keep RabbitMQ credentials out of logs. The original version returned the *raw, unmasked* URL if parsing failed — meaning a parsing bug would leak the password it was designed to hide. Bandit flagged the bare `try/except: pass` (B110); the actual fix was to return a generic placeholder on failure instead of silencing the warning with `# nosec`.
- **`poc-nginx` module (`cloud-design-infra`)**: SSH ingress was hardcoded to `0.0.0.0/0`. The module is currently commented out in both environments, so it isn't a live risk — but rather than leave it as a trap for whoever re-enables it later, the CIDR is now a required variable (`ssh_allowed_cidr`, no default), forcing an explicit IP at the point of use.

---

## Technical Decisions

### Why GitLab CE (not GitHub Actions or Jenkins)?
GitLab CE provides an all-in-one self-hosted solution: source control + CI/CD + runner management + protected branches in a single instance. No external dependencies, full control over the pipeline environment, and closer to a real enterprise setup.

### Why Ansible for GitLab deployment?
Ansible provides idempotent, declarative configuration. The same playbooks can be re-run without side effects — making the setup reproducible and auditable. It also serves as living documentation of every configuration decision made on the VM.

### Why Vagrant + VirtualBox (not AWS EC2)?
For a local development environment, Vagrant provides fully reproducible VMs without cloud costs. Any team member can reproduce the exact environment with `vagrant up` + `./setup.sh`.

### Why AWS ECS EC2 (not Kubernetes or Fargate)?
ECS integrates natively with ALB, ECR, Secrets Manager, CloudWatch, and Service Discovery with minimal operational overhead. EC2 launch type gives visibility into the underlying infrastructure while keeping costs lower than Fargate for always-on workloads.

### Why Terraform (not CloudFormation)?
Terraform is cloud-agnostic, has a rich module ecosystem, and HCL is more readable than JSON/YAML CloudFormation. State management via S3 + DynamoDB locking enables safe team collaboration. Separate staging/production environments with independent backends prevent state cross-contamination.

### Why Bandit + Trivy (not SonarQube)?
- **Bandit** is purpose-built for Python SAST — catches SQL injection patterns, hardcoded secrets, insecure deserialization with zero configuration
- **Trivy** covers runtime CVEs in OS packages and Python dependencies — what Bandit cannot see
- Together they cover **code** and **image** security without SonarQube's 2GB+ RAM requirement (critical given the 4GB VM constraint)

### Why shell runner for Terraform?
Terraform requires direct filesystem access for provider binaries and state operations. The shell executor runs directly on the VM where Terraform and AWS CLI v2 are pre-installed, avoiding Docker-in-Docker complexity for infrastructure jobs.

### Why docker runner for applications?
Application pipelines need isolated, reproducible environments. Each job gets a clean container with the exact Python/Docker version specified — preventing environment drift between runs and ensuring test reproducibility.

### Why a fresh plan in each apply job?
Instead of passing a `tfplan` artifact between jobs, each `apply` job generates a fresh plan immediately before applying. This prevents "Saved plan is stale" errors when a previous pipeline run partially created resources and modified the Terraform state.

### Why gate on scan results instead of report-only?
The original pipelines ran Bandit and Trivy but always exited 0 (`|| true`), so a pipeline could go green with known HIGH/CRITICAL CVEs or SAST findings sitting in the logs, unread. A scan that can't fail a build isn't a control, it's documentation nobody is forced to look at. Gating means real findings block the merge/deploy path — and the `.trivyignore` files are the pressure valve for legitimate exceptions, each requiring a written justification and a review date rather than a silent bypass.

### Why fix `_mask_url()` instead of `# nosec`-ing the Bandit finding?
Bandit's B110 (`try/except: pass`) is often noise, but here it wasn't: the except branch fell through to returning the raw, unmasked URL — the one thing this function exists to prevent from reaching the logs. Suppressing the warning would have hidden a real fail-open bug, not a style nag. When a scanner finding turns out to point at an actual security issue instead of a stylistic one, the fix is to fix it, not to silence the tool that found it.

---

## Audit Commands

### GitLab & Runners

```bash
# List all tasks in GitLab playbook
ansible-playbook --list-tasks playbooks/gitlab.yml

# List all tasks in runners playbook
ansible-playbook --list-tasks playbooks/runners.yml

# Check GitLab service status
vagrant ssh -c "sudo gitlab-ctl status"

# Check GitLab Runner service status
vagrant ssh -c "sudo systemctl status gitlab-runner"

# List registered runners
vagrant ssh -c "sudo gitlab-runner list"

# Verify GitLab is accessible
curl -s -o /dev/null -w "%{http_code}" http://192.168.56.11
```

### Protected Branches

```bash
# Verify protected branches via API
curl -s --header "PRIVATE-TOKEN: <your-token>" \
  "http://192.168.56.11/api/v4/projects/root%2Finventory-app/protected_branches" \
  | python3 -m json.tool
```

### CI/CD Variables

```bash
# Verify CI/CD variables (values are masked in output)
curl -s --header "PRIVATE-TOKEN: <your-token>" \
  "http://192.168.56.11/api/v4/projects/root%2Finventory-app/variables" \
  | python3 -m json.tool
```

### Terraform

```bash
# Verify Terraform on runner
vagrant ssh -c "terraform version"

# Verify AWS CLI on runner
vagrant ssh -c "aws --version"

# Check Terraform state
cd srcs/cloud-design-infra/cloud-design/environments/staging
terraform state list
```

### AWS

```bash
# Verify AWS credentials
aws sts get-caller-identity

# Check ECS services — staging
aws ecs list-services --cluster cloud-design-cluster-staging

# Check ECS services — production
aws ecs list-services --cluster cloud-design-cluster-prod

# Check ECR repositories
aws ecr describe-repositories

# Check Secrets Manager
aws secretsmanager list-secrets --query 'SecretList[?starts_with(Name, `cloud-design/`)].Name'
```

---

## Troubleshooting

**GitLab takes too long to start**
```bash
vagrant ssh -c "sudo gitlab-ctl tail"
# Wait until: "gitlab Reconfigured!"
```

**Runner not picking up jobs**
```bash
vagrant ssh -c "sudo gitlab-runner verify"
vagrant ssh -c "sudo systemctl restart gitlab-runner"
# Check config
vagrant ssh -c "sudo cat /etc/gitlab-runner/config.toml"
```

**Terraform state lock**
```bash
terraform force-unlock <LOCK_ID>
```

**ECR login fails in pipeline**
Verify `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_ACCOUNT_ID`, `AWS_DEFAULT_REGION` are set as **protected + masked** variables in GitLab project Settings → CI/CD → Variables.

**VM clock drift (AWS signature errors)**
```bash
vagrant ssh -c "sudo timedatectl set-ntp true && sudo systemctl restart systemd-timesyncd"
vagrant ssh -c "timedatectl status"
```

**ECS deployment fails**
```bash
aws ecs describe-services \
  --cluster cloud-design-cluster-staging \
  --services inventory-app-service-staging \
  --query 'services[0].events[:5]'
```

---

## Repositories

| Repository | Description | Runner | Pipeline |
|------------|-------------|--------|---------|
| `inventory-app` | Inventory service + PostgreSQL | docker | CI + CD |
| `billing-app` | Billing service + PostgreSQL + RabbitMQ | docker | CI + CD |
| `api-gateway` | API Gateway routing to microservices | docker | CI + CD |
| `cloud-design-infra` | Terraform infrastructure (staging + prod) | shell | Infra pipeline |

All repositories accessible at: `http://192.168.56.11`

---

## Authors

- **Ahmadou Bamba Diéne** — [sdiene]
- **Mouhamed Ngom** — [mhnom]
- **Seynabou Niang** — [sniang]

*Zone01 — DevOps Project*

---

## Changelog

### v1.0.1 (2026-07-13) — Security hardening
- Replaced `api-gateway`, `billing-app`, `inventory-app` source with hardened Dockerfiles (Flask application factory, non-root users, multi-stage builds)
- Removed `|| true` from Bandit and Trivy image scans in all 3 app pipelines — findings now fail the job instead of being silently logged
- Added the Trivy image scan that was missing entirely on `billing-database`, `inventory-database`, and `rabbitmq` — these were pushed to ECR unscanned before
- Added `.trivyignore` per service, each exception documented with a justification and review date
- Added `scan_infra` stage to the `cloud-design-infra` pipeline (`trivy config`), gated, with its own `.trivyignore`
- Added `Makefile` (`make scan-infra`) for local IaC scanning
- Fixed a fail-open bug in `billing-app`'s `_mask_url()`: a parsing failure used to return the raw, unmasked RabbitMQ URL instead of a redacted placeholder
- Hardened `poc-nginx` (currently unused/commented-out module): SSH CIDR is now a required variable instead of a hardcoded `0.0.0.0/0`
- Infra (`cloud-design-infra` Terraform) was **not modified** beyond the above — no AWS account available to test changes against; anything requiring live validation is documented in `.trivyignore` as "not ignored, to fix" rather than applied blind

### v1.0.0 — Initial release
Architecture as described throughout this README before the changes above.