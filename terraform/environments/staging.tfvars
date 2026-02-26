# terraform.staging.tfvars
# Staging environment configuration

aws_region   = "eu-west-3"
project_name = "myapp"
environment  = "staging"

# Database
db_username            = "postgres"
db_password            = "StagingSecurePassword123456789"
db_name                = "appdb"
db_instance_class      = "db.t4g.small"
db_allocated_storage   = 50
db_deletion_protection = false
db_skip_final_snapshot = false

# Redis
redis_node_type       = "cache.t4g.small"
redis_num_cache_nodes = 1

# AppRunner
app_image_uri                      = "123456789012.dkr.ecr.eu-west-3.amazonaws.com/myapp:latest"
app_port                           = 3000
apprunner_cpu                      = "1024"
apprunner_memory                   = "2048"
apprunner_auto_deployments_enabled = true

# Tags
common_tags = {
  Stage      = "Staging"
  Team       = "Platform"
  CostCenter = "Engineering"
}
