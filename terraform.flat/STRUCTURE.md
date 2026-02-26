# Terraform Directory Structure

## Organization

This Terraform project is organized into logical sections for easy navigation and maintenance:

```
terraform/
├── environments/                    # Environment-specific configurations
│   ├── dev.tfvars                  # Development environment variables
│   ├── staging.tfvars              # Staging environment variables
│   └── prod.tfvars                 # Production environment variables
│
├── modules/                         # Reusable Terraform modules
│   └── app_platform/               # Main application platform module
│       ├── main.tf                 # Module resources (VPC, RDS, Redis, AppRunner)
│       ├── variables.tf            # Module input variables
│       ├── outputs.tf              # Module outputs
│       └── README.md               # Module documentation
│
├── docs/                           # Documentation
│   ├── MIGRATION.md                # Migration guide from old structure
│   ├── MODULE_REFACTORING_SUMMARY.md  # Refactoring details
│   └── QUICK_REFERENCE.md          # Quick command reference
│
├── main.tf                         # Root module invocation
├── providers.tf                    # AWS provider configuration
├── variables.tf                    # Root-level variables
├── outputs.tf                      # Output values
├── terraform.tfvars.example        # Example configuration template
└── README.md                       # Root documentation
```

## Quick Navigation

### 📋 Getting Started
- **First Time?** → Read [ROOT README.md](./README.md)
- **Quick Commands?** → See [QUICK_REFERENCE.md](./docs/QUICK_REFERENCE.md)
- **What Changed?** → Check [MIGRATION.md](./docs/MIGRATION.md)

### 🏗️ Infrastructure
- **Module Details** → See [modules/app_platform/README.md](./modules/app_platform/README.md)
- **Module Variables** → [modules/app_platform/variables.tf](./modules/app_platform/variables.tf)
- **Module Outputs** → [modules/app_platform/outputs.tf](./modules/app_platform/outputs.tf)

### 🔧 Configuration
- **Development** → `environments/dev.tfvars`
- **Staging** → `environments/staging.tfvars`
- **Production** → `environments/prod.tfvars`
- **Template** → `terraform.tfvars.example`

### 📚 Documentation
- **Migration Information** → `docs/MIGRATION.md`
- **Refactoring Summary** → `docs/MODULE_REFACTORING_SUMMARY.md`
- **Quick Reference** → `docs/QUICK_REFERENCE.md`

## Deployment Examples

### Development Environment
```bash
terraform plan -var-file="environments/dev.tfvars"
terraform apply -var-file="environments/dev.tfvars"
```

### Staging Environment
```bash
terraform plan -var-file="environments/staging.tfvars"
terraform apply -var-file="environments/staging.tfvars"
```

### Production Environment
```bash
export TF_VAR_db_password="YourSecurePassword123456"
terraform plan -var-file="environments/prod.tfvars"
terraform apply -var-file="environments/prod.tfvars"
```

## Important Files

### Configuration
- `terraform.tfvars.example` — Copy this to start your config
- `environments/*.tfvars` — Environment-specific configurations

### Code
- `main.tf` — Calls the app_platform module
- `providers.tf` — AWS provider setup, version requirements
- `variables.tf` — Root-level variable definitions
- `outputs.tf` — Output values for consumption

### Module (Actual Infrastructure)
- `modules/app_platform/main.tf` — All resources (VPC, RDS, Redis, AppRunner)
- `modules/app_platform/variables.tf` — All input variables (30+ with validation)
- `modules/app_platform/outputs.tf` — All output values (20+)

## File Locations

| Purpose | Path |
|---------|------|
| Dev Variables | `environments/dev.tfvars` |
| Staging Variables | `environments/staging.tfvars` |
| Prod Variables | `environments/prod.tfvars` |
| Config Template | `terraform.tfvars.example` |
| Module Docs | `modules/app_platform/README.md` |
| Migration Info | `docs/MIGRATION.md` |
| Quick Ref | `docs/QUICK_REFERENCE.md` |
| Summary | `docs/MODULE_REFACTORING_SUMMARY.md` |

## What Each Section Contains

### environments/
Contains environment-specific variable files. Each file defines values for:
- Database instance class and storage
- Redis node type and cluster configuration
- AppRunner scaling and deployment settings
- Environment-specific tags

### modules/app_platform/
The reusable module containing all infrastructure resources:
- Network: VPC, subnets, internet gateway, routing tables
- Security: Security groups with proper ingress/egress rules
- Data: RDS PostgreSQL, ElastiCache Redis, subnet groups
- Compute: AppRunner service with IAM roles
- Secrets: Secrets Manager for database passwords

### docs/
Comprehensive documentation:
- **MIGRATION.md** — Understanding the refactoring from monolithic to modular structure
- **MODULE_REFACTORING_SUMMARY.md** — Complete details of all changes
- **QUICK_REFERENCE.md** — Common commands and quick lookups

## Old Files Removed

The following files have been consolidated into the module and can be safely deleted:
```
terraform/network.tf      → modules/app_platform/main.tf
terraform/security.tf     → modules/app_platform/main.tf
terraform/data.tf         → modules/app_platform/main.tf
terraform/apprunner.tf    → modules/app_platform/main.tf
```

These files are no longer needed as all their content is now in `modules/app_platform/main.tf`

## Next Steps

1. **Copy config template**: `cp terraform.tfvars.example terraform.tfvars`
2. **Edit values**: Update `terraform.tfvars` with your specific values
3. **Validate**: Run `terraform init && terraform validate`
4. **Preview**: Run `terraform plan -var-file="terraform.tfvars"`
5. **Deploy**: Run `terraform apply -var-file="terraform.tfvars"`

## Need Help?

- **Quick answers?** → See QUICK_REFERENCE.md
- **Learning the structure?** → Read the root README.md
- **Understanding changes?** → Check MIGRATION.md
- **Deep dive?** → See MODULE_REFACTORING_SUMMARY.md
- **Module details?** → Read modules/app_platform/README.md

---

**Last Updated**: February 26, 2026
