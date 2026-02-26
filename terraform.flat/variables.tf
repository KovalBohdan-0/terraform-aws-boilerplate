# variables.tf - All configuration parameters

variable "aws_region" {
  description = "AWS region for deploying all resources"
  type        = string
  default     = "eu-west-3"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "AWS region must be a valid region string (e.g., eu-west-3)."
  }
}

variable "project_name" {
  description = "Prefix for naming all resources (must be unique across AWS account)"
  type        = string

  validation {
    condition     = length(var.project_name) <= 32 && can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must be lowercase alphanumeric with hyphens, max 32 characters."
  }
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

# --- Networking ---

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "Must be a valid CIDR block."
  }
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
  default     = "10.0.2.0/24"
}

# --- Database ---

variable "db_username" {
  description = "PostgreSQL database administrator username"
  type        = string
  default     = "postgres"

  validation {
    condition     = length(var.db_username) >= 3
    error_message = "Database username must be at least 3 characters."
  }
}

variable "db_password" {
  description = "PostgreSQL password. Should be passed via TF_VAR_db_password environment variable"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 16
    error_message = "Database password must be at least 16 characters for security."
  }
}

variable "db_name" {
  description = "Name of the database to create"
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-z_][a-z0-9_]*$", var.db_name))
    error_message = "Database name must start with letter/underscore, contain only lowercase alphanumeric and underscores."
  }
}

variable "db_engine_version" {
  description = "PostgreSQL engine version"
  type        = string
  default     = "15"
}

variable "db_instance_class" {
  description = "RDS instance class (db.t4g.micro for free tier)"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage" {
  description = "Initial allocated storage in GB"
  type        = number
  default     = 20

  validation {
    condition     = var.db_allocated_storage >= 20 && var.db_allocated_storage <= 65536
    error_message = "Allocated storage must be between 20 and 65536 GB."
  }
}

variable "db_deletion_protection" {
  description = "Enable deletion protection for RDS instance"
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "Skip final snapshot on RDS deletion (NOT recommended for production)"
  type        = bool
  default     = true
}

# --- Redis ---

variable "redis_engine_version" {
  description = "Redis engine version"
  type        = string
  default     = "7.1"
}

variable "redis_node_type" {
  description = "Redis node type (cache.t4g.micro for free tier)"
  type        = string
  default     = "cache.t4g.micro"
}

variable "redis_num_cache_nodes" {
  description = "Number of Redis cache nodes"
  type        = number
  default     = 1

  validation {
    condition     = var.redis_num_cache_nodes >= 1
    error_message = "Number of cache nodes must be at least 1."
  }
}

# --- AppRunner ---

variable "app_image_uri" {
  description = "Docker image URI from ECR (e.g., 123456789012.dkr.ecr.eu-west-3.amazonaws.com/myapp:latest)"
  type        = string

  validation {
    condition     = can(regex(".*\\.dkr\\.ecr\\.", var.app_image_uri))
    error_message = "Must provide a valid ECR image URI."
  }
}

variable "app_port" {
  description = "Port on which the application listens"
  type        = number
  default     = 3000

  validation {
    condition     = var.app_port >= 1024 && var.app_port <= 65535
    error_message = "Port must be between 1024 and 65535."
  }
}

variable "apprunner_cpu" {
  description = "CPU units for AppRunner (256, 512, 1024, 2048, 4096)"
  type        = string
  default     = "1024"

  validation {
    condition     = contains(["256", "512", "1024", "2048", "4096"], var.apprunner_cpu)
    error_message = "CPU must be one of: 256, 512, 1024, 2048, 4096."
  }
}

variable "apprunner_memory" {
  description = "Memory in MB for AppRunner (512, 1024, 2048, 3072, 4096)"
  type        = string
  default     = "2048"

  validation {
    condition     = contains(["512", "1024", "2048", "3072", "4096"], var.apprunner_memory)
    error_message = "Memory must be one of: 512, 1024, 2048, 3072, 4096."
  }
}

variable "apprunner_auto_deployments_enabled" {
  description = "Enable auto-deployments when image pushed to ECR"
  type        = bool
  default     = false
}

# --- Common Tags ---

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default = {
    Terraform = "true"
  }
}
