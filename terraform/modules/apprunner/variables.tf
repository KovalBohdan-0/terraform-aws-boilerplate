# modules/apprunner/variables.tf

variable "resource_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "app_image_uri" {
  description = "ECR image URI for the application"
  type        = string
}

variable "app_port" {
  description = "Application listening port"
  type        = number
  default     = 3000
}

variable "apprunner_cpu" {
  description = "CPU units for AppRunner (256, 512, 1024, 2048)"
  type        = string
  default     = "1024"
}

variable "apprunner_memory" {
  description = "Memory in MB for AppRunner (512, 1024, 2048, 4096)"
  type        = string
  default     = "2048"
}

variable "apprunner_auto_deployments_enabled" {
  description = "Enable automatic deployments from ECR"
  type        = bool
  default     = false
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for VPC connector"
  type        = list(string)
}

variable "apprunner_security_group_id" {
  description = "Security group ID for AppRunner"
  type        = string
}

variable "db_host" {
  description = "Database host address"
  type        = string
}

variable "db_port" {
  description = "Database port"
  type        = number
}

variable "db_name" {
  description = "Database name"
  type        = string
}

variable "db_username" {
  description = "Database username"
  type        = string
}

variable "redis_host" {
  description = "Redis host address"
  type        = string
}

variable "redis_port" {
  description = "Redis port"
  type        = number
  default     = 6379
}

variable "secrets_manager_secret_arn" {
  description = "ARN of Secrets Manager secret for database password"
  type        = string
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}
