# Infrastructure destruction

## ⚠️ Known issue: Timeout during `terraform destroy`

When using **Auto Scaling Group (ASG)** and **Capacity Provider** linked to ECS, the `terraform destroy` command may remain stuck indefinitely with `elapsed` messages.

### Why this issue occurs

The Capacity Provider prevents the ASG from being deleted because it keeps instances active for ECS services. Terraform waits for the ASG to empty, but since the Capacity Provider keeps the instances active, this creates a deadlock.

---

## ✅ Solution: Destruction in 3 steps

### Step 1: Force ECS services to stop

```bash
# Set the desired count to 0 for all services
aws ecs update-service \
  --cluster cloud-design-cluster \
  --service api-gateway-service \
  --desired-count 0 \
  --force-new-deployment

aws ecs update-service \
  --cluster cloud-design-cluster \
  --service inventory-app-service \
  --desired-count 0 \
  --force-new-deployment

aws ecs update-service \
  --cluster cloud-design-cluster \
  --service billing-app-service \
  --desired-count 0 \
  --force-new-deployment

# Do the same for all your services (rabbitmq, DBs, etc.)
```

**Or with an automated script:**

```bash
# List all services and set the desired count to 0
for service in $(aws ecs list-services --cluster cloud-design-cluster --query ‘serviceArns[*]’ --output text); do
  service_name=$(basename $service)
  echo “🔄 Stopping service: $service_name”
  aws ecs update-service \
    --cluster cloud-design-cluster \
    --service $service_name \
    --desired-count 0 \
    --force-new-deployment
done

echo “⏳ Waiting for services to shut down completely (60 seconds)...”
sleep 60
```

### Step 2: Set the Auto Scaling Group to 0

```bash
# Set min, max, and desired capacity to 0
aws autoscaling update-auto-scaling-group \
  --auto-scaling-group-name ecs-asg \
  --min-size 0 \
  --max-size 0 \
  --desired-capacity 0
```

### Step 3: Detach the Capacity Provider from the ECS cluster

```bash
# Detach the capacity provider
aws ecs put-cluster-capacity-providers \
  --cluster cloud-design-cluster \
  --capacity-providers [] \
  --default-capacity-provider-strategy []
```

### Step 4: Terraform destroy

Now Terraform can destroy cleanly:

```bash
terraform destroy
```

---


## 🛡️ Selective destruction (for development)

If you want to destroy only certain resources:

### Destroy only the ALB

```bash
terraform destroy -target=aws_lb.main
```

### Destroy a specific service

```bash
# First stop the service
aws ecs update-service \
  --cluster cloud-design-cluster \
  --service inventory-app-service \
  --desired-count 0

# Wait 60 seconds
sleep 60

# Then destroy with Terraform
terraform destroy -target=module.ecs.aws_ecs_service.inventory_app
```

---

## ⚠️ Persistent error cases

### Error: “ResourceInUseException: The Capacity Provider cannot be deleted”

```bash
# Solution: Force deletion of the capacity provider
aws ecs delete-capacity-provider \
  --capacity-provider cloud-design-capacity-provider
```

### Error: “DependencyViolation: The Auto Scaling group cannot be deleted”

```bash
# Solution: Force deletion of the ASG
aws autoscaling delete-auto-scaling-group \
  --auto-scaling-group-name ecs-asg \
  --force-delete
```

### Error: “Service still has running tasks”

```bash
# Solution: Force the tasks to stop
TASK_ARNS=$(aws ecs list-tasks --cluster cloud-design-cluster --query ‘taskArns[*]’ --output text)

for task in $TASK_ARNS; do
  aws ecs stop-task --cluster cloud-design-cluster --task $task
done

# Wait until all tasks are stopped
sleep 30
```
---

## 📋 Destruction checklist

Before running `terraform destroy`, verify:

- [ ] All ECS services have `desired_count = 0`
- [ ] The ASG has `min_size = 0`, `max_size = 0`, `desired_capacity = 0`
- [ ] The Capacity Provider is detached from the cluster
- [ ] No ECS tasks are running
- [ ] Important data (databases) is backed up

---

## 🔄 Quick reconstruction

After destruction, to redeploy:

```bash
terraform apply
./scripts/update-duckdns.sh
```

---

## 💡 Tip: Development mode

To avoid this issue during development, you can temporarily disable the Capacity Provider:

```hcl
# In modules/ecs/capacity.tf
# Temporarily comment out the Capacity Provider

# resource “aws_ecs_capacity_provider” “ecs” {
#   ...
# }

# resource “aws_ecs_cluster_capacity_providers” “ecs” {
#   ...
# }
```

With this configuration, `terraform destroy` will work without blocking.

---

## 📚 Resources

- [AWS ECS Capacity Providers](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/cluster-capacity-providers.html)
- [Terraform AWS Provider - ECS](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service)
- [Auto Scaling Groups Deletion](https://docs.aws.amazon.com/autoscaling/ec2/userguide/delete-auto-scaling-group.html)

[← Back to main README](../README.md)