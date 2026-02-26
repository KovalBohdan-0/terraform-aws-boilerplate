# terraform.prod.tfvars
# Production environment configuration
# SECURITY: Store sensitive values in environment variables
# Example: export TF_VAR_db_password="SecureProductionPassword123456789"

aws_region   = "eu-west-3"
project_name = "myapp"
environment  = "prod"

# Database - Premium configuration for production
db_username            = "postgres"
db_password            = "ProdPassword123456789" # CHANGE THIS - prefer: export TF_VAR_db_password=...
db_name                = "appdb"
db_instance_class      = "db.t4g.small" # Consider db.t4g.medium or higher for production
db_allocated_storage   = 200
db_deletion_protection = true
db_skip_final_snapshot = false # CRITICAL: Keep backups in production

# Redis - With replication for high availability
redis_node_type       = "cache.t4g.small"
redis_num_cache_nodes = 2 # Multi-node for failover

# AppRunner - Scaled for production
app_image_uri                      = "123456789012.dkr.ecr.eu-west-3.amazonaws.com/myapp:latest"
app_port                           = 3000
apprunner_cpu                      = "2048"
apprunner_memory                   = "4096"
apprunner_auto_deployments_enabled = true

# Tags
common_tags = {
  Stage          = "Production"
  Team           = "Platform"
  CostCenter     = "Engineering"
  BackupRequired = "true"
  Criticality    = "High"
}
