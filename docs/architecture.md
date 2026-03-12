# Project Architecture

## Overview

This project uses Terragrunt to manage AWS ECS infrastructure across multiple environments and regions. For backend setup instructions, see [S3 Backend Setup](s3.md).

## Directory Structure

```
Piotr-Golpys-DevOps-task-NordLayer/
├── modules/
│   └── ecs-service/          # Reusable Terraform module
│       ├── main.tf           # Main resources
│       ├── variables.tf      # Input variables
│       ├── outputs.tf        # Outputs
│       └── README.md         # Module documentation
├── non-prod/
│   ├── dev/                  # Development environment
│   │   ├── eu-north-1/app/
│   │   └── us-east-1/app/
│   ├── tst/                  # Testing environment
│   │   ├── eu-north-1/app/
│   │   └── us-east-1/app/
│   └── val/                  # Validation environment
│       ├── eu-north-1/app/
│       └── us-east-1/app/
├── prod/                     # Production environment
│   ├── eu-north-1/app/
│   └── us-east-1/app/
├── docs/
│   ├── architecture.md
│   └── s3.md                 # Backend setup guide
└── terragrunt.hcl           # Root configuration
```

## Environments

### Non-Production

- **dev** - Development
- **tst** - Testing
- **val** - Validation/Pre-production

### Production

- **prod** - Production

## AWS Regions

Each environment is deployed in two regions:

- **eu-north-1** (Stockholm) - primary region
- **us-east-1** (N. Virginia) - secondary region

## Infrastructure Components

### ECS Service Module

The module creates complete infrastructure for containerized applications:

#### Compute

- **ECS Cluster** - Fargate cluster
- **ECS Service** - service with 2 tasks (desired_count = 2)
- **ECS Task Definition** - task definition with minimal resources:
  - CPU: 256 (0.25 vCPU)
  - Memory: 512 MB
  - Launch Type: FARGATE

#### Networking

- **Default VPC** - uses default VPC in the region
- **Default Subnets** - uses all available subnets
- **Security Groups**:
  - ALB Security Group - allows HTTP traffic (port 80) from internet
  - ECS Tasks Security Group - allows traffic from ALB to container port

#### Load Balancing

- **Application Load Balancer** - public ALB
- **Target Group** - IP type, health checks every 30s
- **Listener** - HTTP on port 80

#### IAM

- **ECS Task Execution Role** - role for ECS to pull images and logs
- **Policy Attachment** - AmazonECSTaskExecutionRolePolicy

#### Monitoring

- **CloudWatch Log Group** - logs from containers
- **Retention** - 7 days

## Terraform State Management

State files are stored in S3 with DynamoDB locking. See [S3 Backend Setup](s3.md) for initial configuration.

### State File Organization

Each environment and region combination has its own isolated state file:

```
nordlayer-terraform-state/
├── non-prod/
│   ├── dev/
│   │   ├── eu-north-1/app/terraform.tfstate
│   │   └── us-east-1/app/terraform.tfstate
│   ├── tst/
│   │   ├── eu-north-1/app/terraform.tfstate
│   │   └── us-east-1/app/terraform.tfstate
│   └── val/
│       ├── eu-north-1/app/terraform.tfstate
│       └── us-east-1/app/terraform.tfstate
└── prod/
    ├── eu-north-1/app/terraform.tfstate
    └── us-east-1/app/terraform.tfstate
```

**Benefits:**

- Isolated blast radius per environment
- Independent deployment cycles
- Easier rollback and recovery
- Team can work on different environments simultaneously

## Deployment Flow

### Quick Start

```bash
# Navigate to environment
cd non-prod/dev/eu-north-1/app

# Initialize
terragrunt init

# Review changes
terragrunt plan

# Deploy
terragrunt apply

# Verify deployment
terragrunt output alb_dns_name
curl http://$(terragrunt output -raw alb_dns_name)
```

### Common Terragrunt Commands

```bash
terragrunt init       # Initialize backend and download modules
terragrunt validate   # Validate configuration syntax
terragrunt plan       # Preview infrastructure changes
terragrunt apply      # Apply infrastructure changes
terragrunt destroy    # Destroy all resources
terragrunt output     # Show output values
```

## Per-Environment Configuration

Each environment has its own `terragrunt.hcl` file with configuration:

```hcl
include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../../modules/ecs-service"
}

inputs = {
  region            = "eu-north-1"
  cluster_name      = "dev"
  service_name      = "dev-app-eu-north"
  desired_count     = 2
  container_image   = "nginx:latest"
  container_port    = 80
  health_check_path = "/"
}
```

## Configuration Variables

| Variable          | Description           | Default Value |
| ----------------- | --------------------- | ------------- |
| region            | AWS Region            | -             |
| cluster_name      | ECS cluster name      | -             |
| service_name      | Service name (unique) | -             |
| desired_count     | Number of tasks       | 2             |
| container_image   | Docker image          | nginx:latest  |
| container_port    | Container port        | 80            |
| health_check_path | Health check path     | /             |

## Outputs

After deployment, the following outputs are available:

```bash
terragrunt output alb_dns_name      # Load balancer DNS
terragrunt output ecs_cluster_id    # ECS cluster ID
terragrunt output ecs_service_name  # Service name
terragrunt output alb_arn           # Load balancer ARN
```

![alt text](image.png)

## Security Best Practices

1. **Encryption at Rest**: State files encrypted with SSE-S3 (see [S3 Setup](s3.md))
2. **Encryption in Transit**: ALB supports HTTPS (certificate can be added via ACM)
3. **Network Isolation**: Security groups restrict traffic between components
4. **IAM Least Privilege**: Roles have minimal required permissions
5. **State Locking**: DynamoDB prevents concurrent modifications
6. **State Versioning**: S3 versioning enables rollback and audit trail

## Monitoring and Logging

### CloudWatch Logs

```bash
# Check logs
aws logs tail /ecs/dev-app-eu-north --follow
```

### ECS Service Status

```bash
# Service status
aws ecs describe-services \
  --cluster dev-cluster \
  --services dev-app-eu-north \
  --region eu-north-1
```

### ALB Health

```bash
# Health check target group
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn> \
  --region eu-north-1
```

## Disaster Recovery

### Backup Strategy

- **State files**: Automatic versioning via S3 (see [S3 Setup](s3.md))
- **Configuration**: Version controlled in Git repository
- **Infrastructure**: Reproducible via Terraform code

### Recovery Procedures

#### Restore Previous State Version

```bash
# List available state versions
aws s3api list-object-versions \
  --bucket nordlayer-terraform-state \
  --prefix non-prod/dev/eu-north-1/app/

# Download specific version
aws s3api get-object \
  --bucket nordlayer-terraform-state \
  --key non-prod/dev/eu-north-1/app/terraform.tfstate \
  --version-id <version-id> \
  terraform.tfstate.backup
```

#### Rebuild Environment

```bash
# Complete environment rebuild
cd non-prod/dev/eu-north-1/app
terragrunt destroy  # Remove existing resources
terragrunt apply    # Recreate from code
```

### Auto Scaling (Optional Enhancement)

Add ECS Service Auto Scaling based on CPU/Memory:

```hcl
resource "aws_appautoscaling_target" "ecs" {
  max_capacity       = 10
  min_capacity       = 2
  resource_id        = "service/${aws_ecs_cluster.this.name}/${aws_ecs_service.this.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}
```

## Multi-Region Strategy

The project supports deployment in multiple regions:

- Each region is independent
- Separate state files
- Separate resources (ALB, ECS, etc.)
- Possibility to add Route53 for global load balancing

## Troubleshooting

### Problem: Task won't start

```bash
# Check logs
aws ecs describe-tasks --cluster <cluster> --tasks <task-id>
aws logs tail /ecs/<service-name> --follow
```

### Problem: Health check fails

```bash
# Check target group
aws elbv2 describe-target-health --target-group-arn <arn>

# Check security groups
# Make sure ALB can connect to tasks
```

### Problem: State lock

```bash
# Remove lock (carefully!)
terragrunt force-unlock <lock-id>
```
