# main.tf - Root module that orchestrates all sub-modules

locals {
  common_tags = merge(
    var.common_tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )

  resource_prefix = "${var.project_name}-${var.environment}"
}

# ============================================================
# NETWORKING MODULE
# ============================================================
module "networking" {
  source = "./modules/networking"

  resource_prefix     = local.resource_prefix
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidr  = var.public_subnet_cidr
  private_subnet_cidr = var.private_subnet_cidr
  common_tags         = local.common_tags
}

# ============================================================
# DATABASE MODULE
# ============================================================
module "database" {
  source = "./modules/database"

  resource_prefix        = local.resource_prefix
  environment            = var.environment
  private_subnet_ids     = module.networking.private_subnet_ids
  db_security_group_id   = module.networking.database_security_group_id
  db_name                = var.db_name
  db_username            = var.db_username
  db_password            = var.db_password
  db_instance_class      = var.db_instance_class
  db_allocated_storage   = var.db_allocated_storage
  db_engine_version      = var.db_engine_version
  db_deletion_protection = var.db_deletion_protection
  db_skip_final_snapshot = var.db_skip_final_snapshot
  common_tags            = local.common_tags
}

# ============================================================
# CACHE MODULE
# ============================================================
module "cache" {
  source = "./modules/cache"

  resource_prefix         = local.resource_prefix
  private_subnet_ids      = module.networking.private_subnet_ids
  redis_security_group_id = module.networking.redis_security_group_id
  redis_node_type         = var.redis_node_type
  redis_num_cache_nodes   = var.redis_num_cache_nodes
  redis_engine_version    = var.redis_engine_version
  common_tags             = local.common_tags
}

# ============================================================
# APP RUNNER MODULE
# ============================================================
module "apprunner" {
  source = "./modules/apprunner"

  resource_prefix                    = local.resource_prefix
  environment                        = var.environment
  app_image_uri                      = var.app_image_uri
  app_port                           = var.app_port
  apprunner_cpu                      = var.apprunner_cpu
  apprunner_memory                   = var.apprunner_memory
  apprunner_auto_deployments_enabled = var.apprunner_auto_deployments_enabled
  private_subnet_ids                 = module.networking.private_subnet_ids
  apprunner_security_group_id        = module.networking.apprunner_security_group_id
  db_host                            = module.database.rds_address
  db_port                            = module.database.rds_port
  db_name                            = var.db_name
  db_username                        = var.db_username
  redis_host                         = module.cache.redis_host
  redis_port                         = module.cache.redis_port
  secrets_manager_secret_arn         = module.database.secrets_manager_secret_arn
  common_tags                        = local.common_tags
}
