# AWS App Platform Infrastructure as Code

A production-ready Terraform configuration for deploying containerized applications on AWS, built with the reusable `app_platform` module.

## Project Structure

```
terraform/
├── main.tf                          # Root module - invokes app_platform module
├── providers.tf                     # AWS provider configuration
├── variables.tf                     # Root input variables
├── outputs.tf                       # Output values (passed through from module)
├── terraform.tfvars.example         # Example variables file (COPY THIS)
├── terraform.dev.tfvars             # Development environment config
├── terraform.staging.tfvars         # Staging environment config
├── terraform.prod.tfvars            # Production environment config
├── .gitignore                       # Git ignore rules
├── .terraform.lock.hcl              # Dependency lock file
└── modules/
    └── app_platform/                # Reusable infrastructure module
        ├── main.tf                  # Resource definitions (consolidated)
        ├── variables.tf             # Module input variables
        ├── outputs.tf               # Module outputs
        └── README.md                # Module documentation
```

## Quick Start

### 1. Initialize Configuration

```bash
cd terraform

# Copy example variables
cp terraform.tfvars.example terraform.tfvars

# Edit with your values
nano terraform.tfvars
```

### 2. Set Up Environment

```bash
# Option A: Use environment variable for password (recommended)
export TF_VAR_db_password="YourSecurePassword123456789"

# Option B: Or set in terraform.tfvars (less secure)
```

### 3. Deploy Infrastructure

```bash
# Validate configuration
terraform validate

# Plan the deployment
terraform plan -var-file="terraform.tfvars"

# Apply to AWS
terraform apply -var-file="terraform.tfvars"
```

### 4. Get Outputs

```bash
# Display all outputs
terraform output

# Get specific value
terraform output apprunner_service_url
```

## Environment-Specific Deployments

### Development

```bash
terraform plan -var-file="terraform.dev.tfvars"
terraform apply -var-file="terraform.dev.tfvars"
```

### Staging

```bash
export TF_VAR_db_password="StagingPassword123456789"
terraform plan -var-file="terraform.staging.tfvars"
terraform apply -var-file="terraform.staging.tfvars"
```

### Production

```bash
# IMPORTANT: Use environment variable for password, NEVER in tfvars
export TF_VAR_db_password="ProductionPassword123456789"
terraform plan -var-file="terraform.prod.tfvars" -out=tfplan
terraform apply tfplan
```

## Module Architecture

This root configuration uses the **`app_platform`** module, which provisions:

### Compute
- **AppRunner**: Managed container service (no EC2 instance management)
- Automatic scaling, health checks, load balancing included

### Database
- **RDS PostgreSQL**: Managed relational database
- Automated backups, encryption at rest, Multi-AZ support

### Cache
- **ElastiCache Redis**: In-memory cache cluster
- High-performance data structures, pub/sub, sessions

### Networking
- **VPC**: Isolated virtual network with CIDR 10.0.0.0/16
- **Public Subnet**: For AppRunner VPC Connector (internet access)
- **Private Subnet**: For RDS and Redis (no internet access)
- **Internet Gateway**: Connectivity to the internet
- **Security Groups**: Least-privilege firewall rules (SG-to-SG)

### Secrets Management
- **AWS Secrets Manager**: Secure password storage
- AppRunner has IAM permissions to retrieve secrets

### Security
- Database requires SSL/TLS connections
- Only AppRunner can connect to database and cache
- Passwords never exposed in logs or state files
- Deletion protection in production
- Automated backups enabled

## Variable Configuration

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `project_name` | Prefix for all resources | `myapp` |
| `app_image_uri` | ECR Docker image URI | `123456789012.dkr.ecr.eu-west-3.amazonaws.com/myapp:latest` |
| `db_password` | Database password (min 16 chars) | Set via `TF_VAR_db_password` |

### Optional Variables with Defaults

| Variable | Default | Values |
|----------|---------|--------|
| `aws_region` | `eu-west-3` | Any AWS region |
| `environment` | `dev` | `dev`, `staging`, `prod` |
| `db_instance_class` | `db.t4g.micro` | `db.t4g.micro`, `db.t4g.small`, etc. |
| `apprunner_cpu` | `1024` | `256`, `512`, `1024`, `2048`, `4096` |
| `apprunner_memory` | `2048` | `512`, `1024`, `2048`, `3072`, `4096` |
| `db_skip_final_snapshot` | `true` | For dev/staging; set to `false` for production |
| `db_deletion_protection` | `false` | Enable in production |

Refer to [modules/app_platform/README.md](modules/app_platform/README.md) for complete variable documentation.

## Output Values

After `terraform apply`, you'll receive:

```
Outputs:

apprunner_service_url = "https://cc7ax3wqwm.eu-west-3.awsapprunner.com"
database_connection_string = "postgresql://rds-host:5432/appdb"
rds_address = "myapp-db.abc123.eu-west-3.rds.amazonaws.com"
redis_cluster_address = "myapp-redis.abc123.0001.euw3.cache.amazonaws.com:6379"
vpc_id = "vpc-0123456789abcdef0"
```

## Deployment Workflow

### Local Testing

```bash
# Format code
terraform fmt -recursive

# Validate syntax
terraform validate

# Security check with tfsec
tfsec .

# Plan without applying
terraform plan -var-file="terraform.dev.tfvars" -out=tfplan
```

### CI/CD Integration

```bash
# In CI/CD pipeline
export TF_VAR_db_password=$DB_PASSWORD_SECRET
export TF_VAR_app_image_uri=$ECR_IMAGE_URI
terraform init
terraform plan -var-file="terraform.prod.tfvars" -out=tfplan
terraform apply tfplan
```

## State Management

### Local State (Current)

⚠️ **Development only** — state file stored locally in `terraform.tfstate`

### Remote State (Recommended for Production)

Configure S3 backend in `providers.tf`:

```hcl
terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "prod/terraform.tfstate"
    region         = "eu-west-3"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}
```

Then initialize:

```bash
terraform init
```

## Updating the Infrastructure

### Scale Up Database

```hcl
# In terraform.prod.tfvars
db_instance_class = "db.t4g.medium"  # From db.t4g.small
```

```bash
terraform plan -var-file="terraform.prod.tfvars"
terraform apply -var-file="terraform.prod.tfvars"
```

### Update Application Image

```bash
export TF_VAR_app_image_uri="123456789012.dkr.ecr.eu-west-3.amazonaws.com/myapp:v2.0"
terraform plan -var-file="terraform.prod.tfvars"
terraform apply -var-file="terraform.prod.tfvars"
```

### Enable Persistence for Redis

```hcl
# Note: Current module uses cluster mode without persistence
# For persistence, extend the module with:
# - EnableAutenticaiton
# - TransitEncryptionEnabled
# - SnapshotRetentionLimit
```

## Destruction

### Delete Development Environment

```bash
terraform destroy -var-file="terraform.dev.tfvars"
```

### Delete Production (with Safety)

```bash
# Production has deletion_protection = true
# First, update tfvars to disable protection:

# Terminal 1: Run destroy (will prompt for confirmation)
export TF_VAR_db_password=$PROD_PASSWORD
terraform destroy -var-file="terraform.prod.tfvars"

# After AppRunner finishes deployment, wait a few seconds:
# Terraform will destroy protected RDS instance
```

## Troubleshooting

### Issue: Validation fails with "project_name must be lowercase alphanumeric"

```
Error: Invalid value for variable

project_name = "MyApp"  # ❌ Invalid - has uppercase
project_name = "my-app" # ✅ Valid - lowercase with hyphen
```

### Issue: Database password validation fails

```
Error: Invalid value for variable

db_password = "short"   # ❌ Too short (< 16 chars)
db_password = "MySecurePassword123456"  # ✅ Valid (16+ chars)
```

### Issue: AppRunner can't connect to database

```
Error: Database connection timeout

# Check:
# 1. RDS is in private subnet ✅
# 2. AppRunner SG allows egress ✅
# 3. RDS SG allows ingress from AppRunner SG ✅
# 4. Application uses SSL for connections ✅
```

## Cost Management

### Estimate Monthly Costs

```bash
# Development (free tier eligible)
- RDS db.t4g.micro: $0-15
- Redis cache.t4g.micro: $0-15
- AppRunner: $10-20
Total: ~$25-50/month (or $0 with free tier)

# Production
- RDS db.t4g.small: $50-100
- Redis cache.t4g.small x2: $100-150
- AppRunner scaled: $30-50
Total: ~$180-300/month
```

### Cost Optimization

- Use free tier instances in dev (`db.t4g.micro`, `cache.t4g.micro`)
- Delete non-production environments when not in use
- Use `redis_num_cache_nodes = 1` in non-prod
- Set `db_skip_final_snapshot = true` in dev only
- Monitor AppRunner concurrency with CloudWatch

## Best Practices Applied

✅ **Infrastructure as Code** — All resources defined in Terraform  
✅ **Modular Design** — Reusable module for multiple environments  
✅ **Least Privilege** — Minimal IAM permissions, SG-based access  
✅ **Security** — Passwords in Secrets Manager, SSL connections  
✅ **Backup Strategy** — Automated RDS backups, configurable retention  
✅ **Input Validation** — All variables validated with meaningful errors  
✅ **Tagging Strategy** — Consistent tagging for cost/compliance tracking  
✅ **Documentation** — Comprehensive comments and README files  
✅ **Environment Parity** — Same module for dev/staging/prod  
✅ **Production Hardening** — Deletion protection, longer backup windows  

## Module Reusability

To use this module in other projects:

```hcl
# In your project's main.tf

module "my_app_platform" {
  source = "../path/to/terraform/modules/app_platform"

  project_name  = "another-app"
  environment   = "prod"
  db_password   = var.db_password
  app_image_uri = var.app_image_uri

  # ... other variables

  common_tags = {
    Project = "MyProject"
  }
}
```

## Further Reading

- [App Platform Module Documentation](modules/app_platform/README.md)
- [AWS App Runner Documentation](https://docs.aws.amazon.com/apprunner/)
- [AWS RDS PostgreSQL Guide](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/CHAP_PostgreSQL.html)
- [AWS ElastiCache Redis Guide](https://docs.aws.amazon.com/AmazonElastiCache/latest/red-ug/WhatIs.html)
- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

## Support & Contribution

For issues or improvements, see the main project documentation.
