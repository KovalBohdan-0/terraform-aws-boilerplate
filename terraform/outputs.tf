# outputs.tf - Aggregated module outputs for application configuration

# ============================================================
# VPC & NETWORKING OUTPUTS
# ============================================================
output "vpc_id" {
  description = "VPC ID"
  value       = module.networking.vpc_id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = module.networking.vpc_cidr
}

output "public_subnet_id" {
  description = "Public subnet ID"
  value       = module.networking.public_subnet_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.networking.private_subnet_ids
}

# ============================================================
# DATABASE OUTPUTS
# ============================================================
output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint (host:port)"
  value       = module.database.rds_endpoint
}

output "rds_address" {
  description = "RDS PostgreSQL host address without port"
  value       = module.database.rds_address
}

output "rds_port" {
  description = "RDS PostgreSQL port"
  value       = module.database.rds_port
}

output "rds_resource_id" {
  description = "RDS resource ID"
  value       = module.database.rds_resource_id
}

output "database_connection_string" {
  description = "PostgreSQL connection string (without password)"
  value       = "postgresql://${module.database.rds_address}:${module.database.rds_port}/${var.db_name}"
  sensitive   = false
}

output "secrets_manager_secret_arn" {
  description = "Secrets Manager secret ARN for database password"
  value       = module.database.secrets_manager_secret_arn
}

output "secrets_manager_secret_id" {
  description = "Secrets Manager secret ID for database password"
  value       = module.database.secrets_manager_secret_id
}

# ============================================================
# CACHE (REDIS) OUTPUTS
# ============================================================
output "redis_host" {
  description = "ElastiCache Redis cluster host address"
  value       = module.cache.redis_host
}

output "redis_port" {
  description = "ElastiCache Redis port"
  value       = module.cache.redis_port
}

output "redis_cluster_address" {
  description = "ElastiCache cluster address for connection string"
  value       = module.cache.redis_cluster_address
}

output "redis_connection_string" {
  description = "Redis connection string"
  value       = module.cache.redis_connection_string
  sensitive   = false
}

# ============================================================
# APPRUNNER OUTPUTS
# ============================================================
output "apprunner_service_url" {
  description = "AppRunner service public URL"
  value       = module.apprunner.apprunner_service_url
}

output "apprunner_service_arn" {
  description = "AppRunner service ARN"
  value       = module.apprunner.apprunner_service_arn
}

output "apprunner_service_id" {
  description = "AppRunner service ID"
  value       = module.apprunner.apprunner_service_id
}

# ============================================================
# SECURITY GROUP OUTPUTS
# ============================================================
output "apprunner_security_group_id" {
  description = "AppRunner security group ID"
  value       = module.networking.apprunner_security_group_id
}

output "db_security_group_id" {
  description = "RDS security group ID"
  value       = module.networking.database_security_group_id
}

output "redis_security_group_id" {
  description = "Redis security group ID"
  value       = module.networking.redis_security_group_id
}
