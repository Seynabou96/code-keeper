# Cloud Design — Microservices on AWS

> A cloud-native microservices application deployed on AWS using Terraform, ECS EC2, and Docker. Deployed via GitLab CI/CD pipelines (see [Code Keeper](../code-keeper/README.md)).

---

## Architecture Overview

```
                    ┌──────────────────────────────────────────────────────────┐
                    │                        AWS Cloud                         │
                    │                                                          │
                    │  ┌────────────────────────────────────────────────────┐  │
                    │  │               VPC (10.0.0.0/16)                    │  │
                    │  │                                                    │  │
                    │  │  ┌─────────────────┐    ┌────────────────────────┐ │  │
                    │  │  │  Public Subnet  │    │    Private Subnet      │ │  │
                    │  │  │  (10.0.1.0/24)  │    │    (10.0.2.0/24)       │ │  │
                    │  │  │                 │    │                        │ │  │
  ┌──────────┐      │  │  │  ┌───────────┐  │    │  ┌──────────────────┐  │ │  │
  │  Users   │──────┼──┼──┼─▶│    ALB    │──┼────┼─▶│   ECS Cluster    │  │ │  │
  └──────────┘      │  │  │  └───────────┘  │    │  │                  │  │ │  │
                    │  │  │                 │    │  │  ┌────────────┐  │  │ │  │
                    │  │  └─────────────────┘    │  │  │ API Gateway│  │  │ │  │
                    │  │                         │  │  │   :3000    │  │  │ │  │
                    │  │                         │  │  └─────┬──────┘  │  │ │  │
                    │  │                         │  │        │         │  │ │  │
                    │  │                         │  │   ┌────┴────┐    │  │ │  │
                    │  │                         │  │   │         │    │  │ │  │
                    │  │                         │  │ ┌─▼──────┐ ┌▼──────┐│  │ │  │
                    │  │                         │  │ │Inventory│ │Billing││  │ │  │
                    │  │                         │  │ │App:8080 │ │App:808││  │ │  │
                    │  │                         │  │ └────┬────┘ └───┬───┘│  │ │  │
                    │  │                         │  │      │          │    │  │ │  │
                    │  │                         │  │ ┌────▼────┐ ┌───▼───┐│  │ │  │
                    │  │                         │  │ │Inventory│ │Billing││  │ │  │
                    │  │                         │  │ │DB :5432 │ │DB:5432││  │ │  │
                    │  │                         │  │ └─────────┘ └───────┘│  │ │  │
                    │  │                         │  │  ┌───────────────┐   │  │ │  │
                    │  │                         │  │  │  RabbitMQ     │   │  │ │  │
                    │  │                         │  │  │  :5672/:15672 │   │  │ │  │
                    │  │                         │  │  └───────────────┘   │  │ │  │
                    │  │                         │  └──────────────────────┘  │ │  │
                    │  │                         └────────────────────────────┘ │  │
                    │  └────────────────────────────────────────────────────────┘  │
                    │                                                              │
                    │  ┌──────────────┐  ┌───────────────┐  ┌───────────────────┐ │
                    │  │     ECR      │  │   Secrets     │  │    CloudWatch     │ │
                    │  │  (Images)    │  │   Manager     │  │  (Logs & Metrics) │ │
                    │  └──────────────┘  └───────────────┘  └───────────────────┘ │
                    └──────────────────────────────────────────────────────────────┘
```

## Components

| Service | Description | Port |
|---------|-------------|------|
| **api-gateway** | Entry point, routes requests to microservices | 3000 |
| **inventory-app** | Manages movie inventory (CRUD operations) | 8080 |
| **inventory-database** | PostgreSQL database for inventory | 5432 |
| **billing-app** | Processes billing via RabbitMQ messages | 8080 |
| **billing-database** | PostgreSQL database for billing | 5432 |
| **rabbitmq** | Message broker for async billing | 5672, 15672 |

---

## Prerequisites

- **AWS CLI** v2 configured with appropriate credentials
- **Terraform** >= 1.0
- **Docker** for local development
- AWS account with permissions for: ECS, EC2, VPC, ECR, ALB, Secrets Manager, CloudWatch, IAM, Route53, Service Discovery

---

## Project Structure

```
cloud-design/
├── environments/
│   ├── staging/
│   │   ├── backend.tf          # S3 backend (staging-cloud-design-ssm-2026)
│   │   ├── main.tf             # Module calls
│   │   ├── outputs.tf
│   │   ├── providers.tf
│   │   ├── secrets.tf          # AWS Secrets Manager data sources
│   │   ├── staging.tfvars      # Staging-specific variables
│   │   ├── variables.tf
│   │   └── scripts/
│   │       └── update-dns.sh   # Updates DuckDNS with ALB DNS after apply
│   └── production/
│       ├── backend.tf          # S3 backend (production-cloud-design-ssm-2026)
│       ├── main.tf
│       ├── outputs.tf
│       ├── providers.tf
│       ├── secrets.tf
│       ├── production.tfvars
│       ├── variables.tf
│       └── scripts/
│           └── update-dns.sh
└── modules/
    ├── alb/                    # Application Load Balancer + listeners
    ├── ecs-ec2/                # ECS cluster, services, tasks, IAM, autoscaling
    ├── network/                # VPC, subnets, security groups
    └── monitoring/             # CloudWatch dashboards + alarms
```

---

## Deployment

### Via GitLab CI/CD Pipeline (recommended)

All deployments are managed via the `cloud-design-infra` GitLab pipeline:

```
push to main
    └──► init → validate → plan → approve ✋ → apply (staging) → update-dns
                                    └──► approve ✋ → apply (production) → update-dns
```

See [Code Keeper README](../code-keeper/README.md) for full pipeline setup.

### AWS Secrets (required before first deploy)

Create the required secrets in AWS Secrets Manager:

```bash
# Inventory DB
aws secretsmanager create-secret --name "cloud-design/inventory-db-url" \
  --secret-string "postgresql://user:password@inventory-db.cloud-design.local:5432/movies_db"
aws secretsmanager create-secret --name "cloud-design/inventory-db-user" --secret-string "your_user"
aws secretsmanager create-secret --name "cloud-design/inventory-db-password" --secret-string "your_password"

# Billing DB
aws secretsmanager create-secret --name "cloud-design/billing-db-url" \
  --secret-string "postgresql://user:password@billing-db.cloud-design.local:5432/users_db"
aws secretsmanager create-secret --name "cloud-design/billing-db-user" --secret-string "your_user"
aws secretsmanager create-secret --name "cloud-design/billing-db-password" --secret-string "your_password"

# RabbitMQ
aws secretsmanager create-secret --name "cloud-design/rabbitmq-user" --secret-string "your_user"
aws secretsmanager create-secret --name "cloud-design/rabbitmq-password" --secret-string "your_password"
aws secretsmanager create-secret --name "cloud-design/rabbitmq-url" \
  --secret-string "amqp://user:password@rabbitmq.cloud-design.local:5672"
```

### DuckDNS Configuration

After each `apply`, `update-dns.sh` automatically updates DuckDNS with the ALB DNS name.

See [DuckDNS Configuration](./docs/DUCKDNS.md) for manual setup details.

---

## Verify Deployment

```bash
# Check ECS cluster status
aws ecs list-services --cluster cloud-design-cluster-staging
aws ecs list-services --cluster cloud-design-cluster-prod

# View service logs
aws logs tail /ecs/api-gateway --follow
aws logs tail /ecs/inventory-app --follow
aws logs tail /ecs/billing-app --follow
```

---

## Monitoring

### CloudWatch Dashboard

- **Dashboard**: `cloud-design-ecs-dashboard`
- **Metrics**: CPU and memory utilization per service
- **Logs**: Application logs per ECS service

### Alarms

| Alarm | Threshold | Description |
|-------|-----------|-------------|
| `ecs-cluster-cpu-high` | CPU > 80% | Cluster-wide CPU alert |
| `ecs-cluster-memory-high` | Memory > 80% | Cluster-wide memory alert |
| `<service>-cpu-high` | CPU > 75% | Per-service CPU alert |
| `<service>-memory-high` | Memory > 75% | Per-service memory alert |
| `application-error-rate` | Errors > 10/5min | Application error rate |

---

## Auto Scaling

### EC2 Auto Scaling (ECS Capacity)

| Parameter | Value |
|-----------|-------|
| Min instances | 3 |
| Desired | 4 |
| Max instances | 6 |

### ECS Service Auto Scaling

| Service | Min tasks | Max tasks | Target CPU | Target Memory |
|---------|-----------|-----------|------------|---------------|
| api-gateway | 1 | 4 | 70% | 70% |
| inventory-app | 1 | 4 | 70% | 70% |
| billing-app | 1 | 4 | 70% | 70% |

Database services and RabbitMQ are not auto-scaled (stateful).

---

## Security

- **VPC isolation**: All services run in private subnets
- **Security Groups**: Restrict traffic to required ports only
- **Service Discovery**: Internal DNS via Route53 private hosted zone (`cloud-design.local`)
- **Secrets Manager**: Database and RabbitMQ credentials fetched at runtime via ECS task execution role
- **No hardcoded credentials**: All sensitive values in Secrets Manager, never in code or Terraform files
- **IAM roles**: Task execution role (ECR pull, secrets, logs) separated from task role (app permissions)

---

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/movies` | List all movies |
| GET | `/api/movies/:id` | Get movie by ID |
| POST | `/api/movies` | Create a movie |
| DELETE | `/api/movies/:id` | Delete a movie |
| POST | `/api/billing` | Create billing order (async via RabbitMQ) |

---

## Destroy Infrastructure

⚠️ Use the GitLab pipeline's manual `destroy_staging` / `destroy_production` jobs — they handle ECS service scale-down and ASG termination before Terraform destroy to avoid timeouts.

```bash
# Delete ECR images
aws ecr batch-delete-image --repository-name inventory-app --image-ids imageTag=latest

# Delete secrets (optional — permanent)
aws secretsmanager delete-secret \
  --secret-id "cloud-design/inventory-db-url" \
  --force-delete-without-recovery
```

---

## Troubleshooting

**ECS tasks not starting**
```bash
aws ecs describe-services \
  --cluster cloud-design-cluster-staging \
  --services inventory-app-service-staging \
  --query 'services[0].events[:5]'
```

**Service discovery issues**
```bash
aws servicediscovery list-services
aws servicediscovery list-namespaces
```

**Check security group rules**
```bash
aws ec2 describe-security-groups --group-ids <sg-id>
```

**Search logs for errors**
```bash
aws logs filter-log-events \
  --log-group-name /ecs/api-gateway \
  --filter-pattern "ERROR"
```

---

## Authors

- **Ahmadou Bamba Diéne** — [sdiene]
- **Mouhamed Ngom** — [mhnom]
- **Seynabou Niang** — [sniang]

*Zone01 — DevOps Project*