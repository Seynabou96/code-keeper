# Cloud Design - Microservices on AWS

A cloud-native microservices application deployed on AWS using Terraform, ECS, and Docker.

## Architecture Overview

```
                                    ┌─────────────────────────────────────────────────────────────┐
                                    │                         AWS Cloud                           │
                                    │  ┌───────────────────────────────────────────────────────┐  │
                                    │  │                    VPC (10.0.0.0/16)                  │  │
                                    │  │                                                       │  │
                                    │  │  ┌──────────────────┐    ┌──────────────────────────┐ │  │
                                    │  │  │  Public Subnet   │    │     Private Subnet       │ │  │
                                    │  │  │  (10.0.1.0/24)   │    │     (10.0.2.0/24)        │ │  │
                                    │  │  │                  │    │                          │ │  │
         ┌──────────┐               │  │  │  ┌────────────┐  │    │  ┌────────────────────┐  │ │  │
         │  Users   │───────────────┼──┼──┼─▶│    ALB     │  │    │  │   ECS Cluster      │  │ │  │
         └──────────┘               │  │  │  │            │──┼────┼─▶│                    │  │ │  │
                                    │  │  │  └────────────┘  │    │  │  ┌──────────────┐  │  │ │  │
                                    │  │  │                  │    │  │  │ API Gateway  │  │  │ │  │
                                    │  │  └──────────────────┘    │  │  │   :3000      │  │  │ │  │
                                    │  │                          │  │  └──────┬───────┘  │  │ │  │
                                    │  │                          │  │         │          │  │ │  │
                                    │  │                          │  │    ┌────┴────┐     │  │ │  │
                                    │  │                          │  │    │         │     │  │ │  │
                                    │  │                          │  │ ┌──▼───┐ ┌───▼──┐  │  │ │  │
                                    │  │                          │  │ │Invent│ │Billin│  │  │ │  │
                                    │  │                          │  │ │ory   │ │g App │  │  │ │  │
                                    │  │                          │  │ │:8080 │ │:8080 │  │  │ │  │
                                    │  │                          │  │ └──┬───┘ └───┬──┘  │  │ │  │
                                    │  │                          │  │    │         │     │  │ │  │
                                    │  │                          │  │ ┌──▼───┐ ┌───▼──┐  │  │ │  │
                                    │  │                          │  │ │Invent│ │Billin│  │  │ │  │
                                    │  │                          │  │ │ory DB│ │g DB  │  │  │ │  │
                                    │  │                          │  │ │:5432 │ │:5432 │  │  │ │  │
                                    │  │                          │  │ └──────┘ └──────┘  │  │ │  │
                                    │  │                          │  │                    │  │ │  │
                                    │  │                          │  │  ┌──────────────┐  │  │ │  │
                                    │  │                          │  │  │  RabbitMQ    │  │  │ │  │
                                    │  │                          │  │  │  :5672       │  │  │ │  │
                                    │  │                          │  │  └──────────────┘  │  │ │  │
                                    │  │                          │  └────────────────────┘  │ │  │
                                    │  │                          └──────────────────────────┘ │  │
                                    │  └───────────────────────────────────────────────────────┘  │
                                    │                                                             │
                                    │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
                                    │  │     ECR     │  │  Secrets    │  │    CloudWatch       │  │
                                    │  │  (Images)   │  │  Manager    │  │  (Logs & Metrics)   │  │
                                    │  └─────────────┘  └─────────────┘  └─────────────────────┘  │
                                    └─────────────────────────────────────────────────────────────┘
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

## Prerequisites

- **AWS CLI** configured with appropriate credentials
- **Terraform** >= 1.0
- **Docker** for local development
- **AWS Account** with permissions for: ECS, EC2, VPC, ECR, Secrets Manager, CloudWatch, IAM

## Project Structure

```
.
├── cloud-design
│   ├── docker
│   │   ├── docker-compose.yaml
│   │   └── srcs
│   │       ├── api-gateway
│   │       │   ├── app
│   │       │   │   └── server.py
│   │       │   ├── Dockerfile
│   │       │   └── requirements.txt
│   │       ├── billing-app
│   │       │   ├── app
│   │       │   │   └── server.py
│   │       │   ├── Dockerfile
│   │       │   ├── healthcheck.py
│   │       │   └── requirements.txt
│   │       ├── billing-database
│   │       │   ├── Dockerfile
│   │       │   └── entrypoint.sh
│   │       ├── inventory-app
│   │       │   ├── app
│   │       │   │   └── server.py
│   │       │   ├── Dockerfile
│   │       │   ├── healthcheck.py
│   │       │   ├── requirements.txt
│   │       │   └── terraform.tfstate
│   │       ├── inventory-database
│   │       │   ├── Dockerfile
│   │       │   └── entrypoint.sh
│   │       └── rabbitMQ
│   │           ├── Dockerfile
│   │           └── entrypoint.sh
│   ├── infra
│   │   ├── alb.tf
│   │   ├── backend.tf
│   │   ├── main.tf
│   │   ├── modules
│   │   │   ├── compute
│   │   │   │   ├── main.tf
│   │   │   │   ├── outputs.tf
│   │   │   │   ├── security-groups.tf
│   │   │   │   └── variables.tf
│   │   │   ├── ecs
│   │   │   │   ├── autoscaling.tf
│   │   │   │   ├── capacity.tf
│   │   │   │   ├── cluster.tf
│   │   │   │   ├── iam.tf
│   │   │   │   ├── logs.tf
│   │   │   │   ├── outputs.tf
│   │   │   │   ├── security-group.tf
│   │   │   │   ├── services.tf
│   │   │   │   ├── tasks.tf
│   │   │   │   └── variables.tf
│   │   │   ├── monitoring
│   │   │   │   ├── main.tf
│   │   │   │   ├── outputs.tf
│   │   │   │   └── variables.tf
│   │   │   └── network
│   │   │       ├── main.tf
│   │   │       ├── outputs.tf
│   │   │       └── variables.tf
│   │   ├── monitoring.tf
│   │   ├── outputs.tf
│   │   ├── providers.tf
│   │   ├── scripts
│   │   │   ├── update-dns.sh
│   │   ├── secrets.tf
│   │   └── variables.tf
│   └── README.md
└── StateTerraform
    ├── main.tf
    └── providers.tf
```

## Setup & Deployment

### 1. Create AWS Secrets

Before deploying, create the required secrets in AWS Secrets Manager:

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

### 2. Build and Push Docker Images

```bash
# Authenticate to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com

# Build and push each image
cd docker/srcs

for service in inventory-database billing-database inventory-app billing-app api-gateway rabbitMQ; do
  docker build -t $service ./$service
  docker tag $service:latest <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/$service:latest
  docker push <ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/$service:latest
done
```

### 3. Deploy Infrastructure

```bash
cd cloud-design/infra

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the configuration
terraform apply
```
#### DuckDNS configuration for ALB
--- 

[DuckDNS Configuration & Domain Name](./docs/DUCKDNS.md)

---

### 4. Verify Deployment

```bash
# Check ECS services status
aws ecs list-services --cluster cloud-design-cluster

# View service logs
aws logs tail /ecs/api-gateway --follow
```

## Monitoring

### CloudWatch Dashboard

Access the monitoring dashboard in AWS Console:
- **Dashboard name**: `cloud-design-ecs-dashboard`
- **Metrics**: CPU, Memory utilization per service
- **Logs**: API Gateway logs, Application errors

### Alarms

| Alarm | Threshold | Description |
|-------|-----------|-------------|
| `ecs-cluster-cpu-high` | CPU > 80% | Cluster-wide CPU alert |
| `ecs-cluster-memory-high` | Memory > 80% | Cluster-wide memory alert |
| `<service>-cpu-high` | CPU > 75% | Per-service CPU alerts |
| `<service>-memory-high` | Memory > 75% | Per-service memory alerts |
| `application-error-rate` | Errors > 10/5min | Application error rate |

### Viewing Logs

```bash
# API Gateway logs
aws logs tail /ecs/api-gateway --follow

# Inventory app logs
aws logs tail /ecs/inventory-app --follow

# Billing app logs
aws logs tail /ecs/billing-app --follow
```

## Security

### Network Security

- **VPC Isolation**: All services run in a private subnet
- **Security Groups**: Restrict traffic to required ports only
- **VPC Endpoints**: Private access to AWS services (ECR, Secrets Manager, CloudWatch)

### Secrets Management

- Database credentials stored in **AWS Secrets Manager**
- ECS tasks retrieve secrets at runtime via IAM roles
- No hardcoded credentials in code or configuration

### IAM Roles

- **ECS Task Execution Role**: Pull images, retrieve secrets, write logs
- **ECS Task Role**: Application-level permissions
- **EC2 Instance Role**: ECS agent, SSM access

## Local Development

```bash
cd docker

# Create .env file with required variables
cp .env.example .env

# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/movies` | List all movies |
| GET | `/api/movies/:id` | Get movie by ID |
| POST | `/api/movies` | Create a movie |
| DELETE | `/api/movies/:id` | Delete a movie |
| POST | `/api/billing` | Create billing order (async via RabbitMQ) |

## Auto Scaling

### EC2 Auto Scaling (ECS Capacity)

The ECS cluster uses an Auto Scaling Group for EC2 instances:

| Parameter | Value |
|-----------|-------|
| Min instances | 3 |
| Desired | 4 |
| Max instances | 6 |

### ECS Service Auto Scaling

Application services scale automatically based on CPU/Memory utilization:

| Service | Min | Max | Target CPU | Target Memory |
|---------|-----|-----|------------|---------------|
| api-gateway | 1 | 4 | 70% | 70% |
| inventory-app | 1 | 4 | 70% | 70% |
| billing-app | 1 | 4 | 70% | 70% |

**Note**: Database services (inventory-db, billing-db) and RabbitMQ are not auto-scaled (stateful services).

**Scaling behavior**:
- **Scale out**: Triggers when CPU or Memory > 70% (cooldown: 60s)
- **Scale in**: Triggers when metrics drop below target (cooldown: 300s)

## Cost Optimization

- **EC2 Instance Type**: t3.small for ECS nodes (cost-effective)
- **Auto Scaling**: EC2 (3-6 instances) + ECS services (1-4 tasks)
- **Log Retention**: 7 days (adjustable in `logs.tf`)
- **VPC Endpoints**: Reduce NAT Gateway costs for AWS service access

## Cleanup

### Destroy all resources

⚠️ **Important:** Destruction requires specific steps to avoid timeouts.

👉 **[Follow the complete destruction guide](./docs/DESTRUCTION.md)**

Or use the automated script:
```bash
./scripts/destroy-infrastructure.sh
```

### Destroy images and secrets


```bash

# Delete ECR images
aws ecr batch-delete-image --repository-name <repo> --image-ids imageTag=latest

# Delete secrets (optional)
aws secretsmanager delete-secret --secret-id "cloud-design/inventory-db-url" --force-delete-without-recovery
```

## Troubleshooting

### ECS Tasks Not Starting

```bash
# Check task definition
aws ecs describe-task-definition --task-definition inventory-app

# Check service events
aws ecs describe-services --cluster cloud-design-cluster --services inventory-app-service
```

### Connection Issues

```bash
# Verify service discovery
aws servicediscovery list-services

# Check security group rules
aws ec2 describe-security-groups --group-ids <sg-id>
```

### Log Analysis

```bash
# Search for errors
aws logs filter-log-events --log-group-name /ecs/api-gateway \
  --filter-pattern "ERROR"
```

## Author

Cloud Design Project - Zone01
- **Ahmadou Bamba Diéne** - [sdiene](https://gitea.example.com/jdupont)
- **Mouhamed Ngom** - [mhnom](https://gitea.example.com/mmartin)
- **Seynabou Niang** - [sniang](https://gitea.example.com/pdurand)

## License

This project is for educational purposes.
