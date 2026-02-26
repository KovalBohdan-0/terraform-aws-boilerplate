# terraform.dev.tfvars
# Development environment configuration

aws_region   = "eu-west-3"
project_name = "myapp"
environment  = "dev"

# Database
db_username = "postgres"
# db_password - Use environment variable TF_VAR_db_password instead (see deploy script)
db_name                = "appdb"
db_instance_class      = "db.t4g.micro"
db_allocated_storage   = 20
db_deletion_protection = false
db_skip_final_snapshot = true

# Redis
redis_node_type       = "cache.t4g.micro"
redis_num_cache_nodes = 1

# AppRunner
app_image_uri                      = "123456789012.dkr.ecr.eu-west-3.amazonaws.com/myapp:latest"
app_port                           = 3000
apprunner_cpu                      = "1024"
apprunner_memory                   = "2048"
apprunner_auto_deployments_enabled = false

# Tags
common_tags = {
  Stage      = "Development"
  Team       = "Platform"
  CostCenter = "Engineering"
}




