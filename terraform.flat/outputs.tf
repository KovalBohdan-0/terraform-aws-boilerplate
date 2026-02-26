# outputs.tf - Key resource attributes

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint (host:port)"
  value       = aws_db_instance.postgres.endpoint
}

output "rds_address" {
  description = "RDS PostgreSQL host address without port"
  value       = aws_db_instance.postgres.address
}

output "rds_port" {
  description = "RDS PostgreSQL port"
  value       = aws_db_instance.postgres.port
}

output "rds_resource_id" {
  description = "RDS resource ID"
  value       = aws_db_instance.postgres.resource_id
}

output "redis_host" {
  description = "ElastiCache Redis cluster host address"
  value       = aws_elasticache_cluster.redis.cache_nodes[0].address
}

output "redis_port" {
  description = "ElastiCache Redis port"
  value       = aws_elasticache_cluster.redis.port
}

output "redis_cluster_address" {
  description = "ElastiCache cluster address for connection string"
  value       = "${aws_elasticache_cluster.redis.cache_nodes[0].address}:${aws_elasticache_cluster.redis.port}"
}

output "apprunner_service_url" {
  description = "AppRunner service public URL"
  value       = "https://${aws_apprunner_service.app.service_url}"
}

output "apprunner_service_arn" {
  description = "AppRunner service ARN"
  value       = aws_apprunner_service.app.arn
}

output "apprunner_service_id" {
  description = "AppRunner service ID"
  value       = aws_apprunner_service.app.service_id
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

# Connection strings for application configuration
output "database_connection_string" {
  description = "PostgreSQL connection string template"
  value       = "postgresql://${aws_db_instance.postgres.address}:${aws_db_instance.postgres.port}/${var.db_name}"
  sensitive   = false
}

output "redis_connection_string" {
  description = "Redis connection string"
  value       = "redis://${aws_elasticache_cluster.redis.cache_nodes[0].address}:${aws_elasticache_cluster.redis.port}"
  sensitive   = false
}

output "public_subnet_id" {
  description = "Public subnet ID"
  value       = aws_subnet.public.id
}

output "private_subnet_id" {
  description = "Private subnet ID"
  value       = aws_subnet.private.id
}

output "apprunner_security_group_id" {
  description = "AppRunner security group ID"
  value       = aws_security_group.apprunner.id
}

output "db_security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.db.id
}

output "redis_security_group_id" {
  description = "Redis security group ID"
  value       = aws_security_group.redis.id
}

output "secrets_manager_secret_id" {
  description = "Secrets Manager secret ID for database password"
  value       = aws_secretsmanager_secret.db_password.id
}

output "secrets_manager_secret_arn" {
  description = "Secrets Manager secret ARN for database password"
  value       = aws_secretsmanager_secret.db_password.arn
}

