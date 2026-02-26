# Production AWS Infrastructure Boilerplate (Terraform + App Runner + RDS + ElastiCache)

A production-grade, modular Infrastructure-as-Code (IaC) boilerplate deploying a containerized NestJS application to **AWS App Runner** connected to **Amazon RDS (PostgreSQL)** and **Amazon ElastiCache (Redis)** via an isolated VPC.

Features automated multi-environment provisioning (`dev`, `staging`, `prod`), zero-downtime container deployments via Amazon ECR, and automated credential injection via AWS Secrets Manager.

---

## Architecture

```
                       ┌──────────────────────────────────────────────┐
                       │                   AWS Cloud                  │
                       │                                              │
                       │   ┌──────────────────────────────────────┐   │
                       │   │            AWS App Runner            │   │
                       │   │  (Auto-scaling NestJS Container)     │   │
                       │   └──────────────────┬───────────────────┘   │
                       │                      │ VPC Connector         │
                       │                      ▼                       │
                       │   ┌──────────────────────────────────────┐   │
                       │   │               AWS VPC                │   │
                       │   │                                      │   │
                       │   │   ┌──────────────┐ ┌─────────────┐   │   │
                       │   │   │  Amazon RDS  │ │ ElastiCache │   │   │
                       │   │   │ (PostgreSQL) │ │   (Redis)   │   │   │
                       │   │   └──────────────┘ └─────────────┘   │   │
                       │   └──────────────────────────────────────┘   │
                       │                      ▲                       │
                       │                      │ Secrets               │
                       │   ┌──────────────────┴───────────────────┐   │
                       │   │         AWS Secrets Manager          │   │
                       │   └──────────────────────────────────────┘   │
                       └──────────────────────────────────────────────┘
```

## Stack

* **Compute**: [AWS App Runner](https://aws.amazon.com/apprunner/) (fully managed container runner with automated scaling)
* **Application**: NestJS (TypeScript), containerized with Docker
* **Database**: Amazon RDS PostgreSQL (isolated in private database subnets)
* **Cache**: Amazon ElastiCache Redis (in-memory caching & session management)
* **Networking**: Custom VPC with public and private subnets, NAT Gateway / VPC Connector
* **Secrets**: AWS Secrets Manager (database password rotated and injected at runtime)
* **Infrastructure**: Modular Terraform (reusable modules for App Runner, RDS, ElastiCache, VPC)

---

## Repository Structure

```text
terraform-aws-boilerplate/
├── app/                  # Containerized NestJS application source
│   ├── src/
│   │   ├── cache/        # Redis cache service
│   │   ├── database/     # PostgreSQL connection & migrations
│   │   └── health/       # Health check probes (readiness/liveness)
│   ├── Dockerfile        # Production multi-stage Docker build
│   └── Dockerfile.dev    # Local hot-reload container build
├── terraform/            # Modular Infrastructure as Code
│   ├── modules/
│   │   ├── apprunner/    # App Runner service, VPC connector & IAM roles
│   │   ├── cache/        # ElastiCache Redis replication group & subnet group
│   │   ├── database/     # RDS PostgreSQL instance, security groups & parameter group
│   │   └── networking/   # Custom VPC, subnets, route tables & security groups
│   └── environments/     # Environment configurations (dev, staging, prod)
│       ├── dev.tfvars
│       ├── staging.tfvars
│       └── prod.tfvars
├── deploy.ps1            # Automated end-to-end PowerShell deployment script
├── deploy.config.json    # Deployment configuration parameters
└── docker-compose.yml    # Local development stack (App + Postgres + Redis)
```

---

## Prerequisites

1. **Terraform** (v1.0+) – [Download](https://www.terraform.io/downloads)
2. **AWS CLI** (v2) – [Download](https://aws.amazon.com/cli/)
3. **Docker Desktop** – [Download](https://www.docker.com/products/docker-desktop)
4. **AWS Credentials**:
   ```bash
   aws configure
   # Or via AWS SSO:
   aws sso login --profile <your-profile>
   ```

---

## Deployment Workflow

### 1. Automated Deployment (`deploy.ps1`)

The included PowerShell deployment script automates the complete release lifecycle:
1. Validates AWS credentials and active region.
2. Ensures the target Amazon ECR repository exists.
3. Authenticates Docker with AWS ECR.
4. Builds and tags the production Docker image.
5. Pushes the image to Amazon ECR.
6. Injects the database password safely from `$env:DB_PASSWORD`.
7. Executes `terraform init` and `terraform apply` targeting the selected environment.

```powershell
# Set database master password in environment
$env:DB_PASSWORD = "YourSecurePassword123456789"

# Deploy to Dev (Default)
.\deploy.ps1

# Deploy to Staging
.\deploy.ps1 -Environment staging

# Plan Production without applying (Dry Run)
.\deploy.ps1 -Environment prod -DryRun
```

---

## Multi-Environment Configuration

Three distinct environments are defined under `terraform/environments/`:

| Setting | Dev (`dev.tfvars`) | Staging (`staging.tfvars`) | Production (`prod.tfvars`) |
| :--- | :--- | :--- | :--- |
| **RDS Instance Class** | `db.t4g.micro` | `db.t4g.small` | `db.t4g.small` (scalable) |
| **Allocated Storage** | 20 GB | 50 GB | 200 GB |
| **Deletion Protection** | Disabled (`false`) | Disabled (`false`) | **Enabled (`true`)** |
| **Skip Final Snapshot** | Yes (`true`) | No (`false`) | **No (`false`)** |
| **ElastiCache Nodes** | 1 node (`cache.t4g.micro`) | 1 node (`cache.t4g.small`) | **2 nodes (Multi-AZ / HA)** |
| **App Runner CPU / RAM** | 1 vCPU / 2 GB RAM | 1 vCPU / 2 GB RAM | 2 vCPU / 4 GB RAM |
| **Auto Deployments** | Disabled | Enabled | Enabled |

---

## Local Development vs Cloud Deployment

* **Local Development**: Run `docker compose up` to start PostgreSQL and Redis locally with live code reload via `Dockerfile.dev`.
* **AWS Cloud**: App Runner pulls the hardened production image directly from Amazon ECR and securely connects to RDS and ElastiCache via the VPC Connector.

---

## Security Best Practices

* **Zero Hardcoded Secrets**: Secrets and passwords are never checked into version control. Database passwords are injected dynamically through `TF_VAR_db_password` and stored in AWS Secrets Manager.
* **Network Isolation**: RDS PostgreSQL and ElastiCache Redis are provisioned strictly inside private VPC subnets with no public internet ingress.
* **IAM Least Privilege**: Custom IAM instance and execution roles grant minimal necessary permissions for App Runner to pull ECR images and read Secrets Manager values.

---

## License

MIT
