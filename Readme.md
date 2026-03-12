# AWS-native Technical Task for DevOps Role

You are asked to design and implement a minimal but production-oriented infrastructure for a simple stateless HTTP service running on ECS Fargate provisioned via Terraform + Terragrunt.

The service itself can be nginx or any minimal container (no app code required). Focus is on infrastructure, security, and design decisions, not application logic.

## Tasks

You should perform the following tasks:

- Setup Github CI/CD pipeline to execute terragrunt Plan on every MR with manual Apply job.
- **Create a terraform module** to provision application infrastructure.
  - Feel free to use public terraform modules.
  - Use the default VPC (for Networking).
    
  **- Compute:**
    - ECS Cluster
    - ECS Service
    - ECS Task definition
    - ALB in front of the service
    - Set minimal resource limits, .25 vCPU / 512 RAM
    - 2 tasks running
      
  **- Observability**
    - Setup appropriate app monitoring / alerting / logging.
 
  **- Deployment**
    - Create a Terragrunt unit to deploy the application.
    - Think how it would scale when we introduce multiple environments.
    - Store state in encrypted S3 Bucket.

  **- Documentation**

  Write documentation covering:
    - Architecture overview
    - How to deploy
    - Key design decisions
    - What would you improve with more time?

  **- Version Control**
  - Publish via multiple commits with reasonable commit messages
