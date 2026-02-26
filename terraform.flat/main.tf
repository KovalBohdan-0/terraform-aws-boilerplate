# main.tf - Infrastructure resource definitions
# Consolidated: network, security, data layer, and compute

# ============================================================
# LOCALS - Common patterns and tags
# ============================================================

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
# NETWORKING - VPC, Subnets, Internet Gateway, Route Tables
# ============================================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-vpc"
    }
  )
}

# Get available AZs for the region
data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-public-subnet"
      Type = "Public"
    }
  )
}

resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-private-subnet"
      Type = "Private"
    }
  )
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-igw"
    }
  )
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-public-rt"
    }
  )
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ============================================================
# SECURITY GROUPS - Firewall rules
# ============================================================

resource "aws_security_group" "apprunner" {
  name        = "${local.resource_prefix}-apprunner-sg"
  description = "Security group for AppRunner VPC Connector"
  vpc_id      = aws_vpc.main.id

  # Allow all outgoing traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-apprunner-sg"
    }
  )
}

resource "aws_security_group" "db" {
  name        = "${local.resource_prefix}-db-sg"
  description = "Security group for RDS PostgreSQL"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL from AppRunner"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.apprunner.id]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-db-sg"
    }
  )
}

resource "aws_security_group" "redis" {
  name        = "${local.resource_prefix}-redis-sg"
  description = "Security group for ElastiCache Redis"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Redis from AppRunner"
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.apprunner.id]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-redis-sg"
    }
  )
}

# ============================================================
# DATA LAYER - RDS PostgreSQL and ElastiCache Redis
# ============================================================

resource "aws_db_subnet_group" "main" {
  name        = "${local.resource_prefix}-db-subnet-group"
  description = "Subnet group for RDS PostgreSQL"
  subnet_ids  = [aws_subnet.private.id, aws_subnet.public.id]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-db-subnet-group"
    }
  )
}

resource "aws_db_instance" "postgres" {
  identifier = "${local.resource_prefix}-db"

  # Engine configuration
  engine            = "postgres"
  engine_version    = var.db_engine_version
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"

  # Credentials
  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  # Network and access
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false

  # Backup and maintenance
  skip_final_snapshot             = var.db_skip_final_snapshot
  final_snapshot_identifier       = var.db_skip_final_snapshot ? null : "${local.resource_prefix}-final-snapshot"
  deletion_protection             = var.db_deletion_protection
  backup_retention_period         = var.environment == "prod" ? 30 : 7
  backup_window                   = "03:00-04:00"
  maintenance_window              = "mon:04:00-mon:05:00"
  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-postgres"
    }
  )

  depends_on = [aws_db_subnet_group.main]
}

resource "aws_elasticache_subnet_group" "redis" {
  name        = "${local.resource_prefix}-redis-subnet-group"
  description = "Subnet group for ElastiCache Redis"
  subnet_ids  = [aws_subnet.private.id, aws_subnet.public.id]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-redis-subnet-group"
    }
  )
}

resource "aws_elasticache_cluster" "redis" {
  cluster_id = "${local.resource_prefix}-redis"

  engine               = "redis"
  engine_version       = var.redis_engine_version
  node_type            = var.redis_node_type
  num_cache_nodes      = var.redis_num_cache_nodes
  parameter_group_name = "default.redis7"
  port                 = 6379

  subnet_group_name  = aws_elasticache_subnet_group.redis.name
  security_group_ids = [aws_security_group.redis.id]

  # Maintenance
  maintenance_window     = "mon:05:00-mon:06:00"
  notification_topic_arn = null

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-redis"
    }
  )

  depends_on = [aws_elasticache_subnet_group.redis]
}

# ============================================================
# SECRETS MANAGER - Secure password storage
# ============================================================

resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${local.resource_prefix}/db-password"
  recovery_window_in_days = var.environment == "prod" ? 30 : (var.environment == "staging" ? 7 : 0)

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-db-password-secret"
    }
  )
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = var.db_password
}

# ============================================================
# IAM ROLES & POLICIES
# ============================================================

# Role for AppRunner to pull images from ECR
data "aws_iam_policy_document" "apprunner_ecr_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["build.apprunner.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "apprunner_ecr" {
  name               = "${local.resource_prefix}-apprunner-ecr-role"
  assume_role_policy = data.aws_iam_policy_document.apprunner_ecr_assume_role.json

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-apprunner-ecr-role"
    }
  )
}

resource "aws_iam_role_policy_attachment" "apprunner_ecr" {
  role       = aws_iam_role.apprunner_ecr.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess"
}

# Role for AppRunner instance to access Secrets Manager
data "aws_iam_policy_document" "apprunner_instance_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["tasks.apprunner.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "apprunner_instance" {
  name               = "${local.resource_prefix}-apprunner-instance-role"
  assume_role_policy = data.aws_iam_policy_document.apprunner_instance_assume_role.json

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-apprunner-instance-role"
    }
  )
}

resource "aws_iam_role_policy" "apprunner_instance_secrets" {
  name = "${local.resource_prefix}-apprunner-instance-secrets"
  role = aws_iam_role.apprunner_instance.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = [
          aws_secretsmanager_secret.db_password.arn
        ]
      }
    ]
  })
}

# ============================================================
# APP RUNNER - Managed compute service
# ============================================================

resource "aws_apprunner_vpc_connector" "main" {
  vpc_connector_name = "${local.resource_prefix}-vpc-connector"
  subnets            = [aws_subnet.private.id, aws_subnet.public.id]
  security_groups    = [aws_security_group.apprunner.id]

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-vpc-connector"
    }
  )
}

resource "aws_apprunner_service" "app" {
  service_name = "${local.resource_prefix}-service"

  source_configuration {
    image_repository {
      image_identifier      = var.app_image_uri
      image_repository_type = "ECR"

      image_configuration {
        port = tostring(var.app_port)

        runtime_environment_variables = {
          DATABASE_HOST = aws_db_instance.postgres.address
          DATABASE_PORT = tostring(aws_db_instance.postgres.port)
          DATABASE_NAME = var.db_name
          DATABASE_USER = var.db_username
          REDIS_HOST    = aws_elasticache_cluster.redis.cache_nodes[0].address
          REDIS_PORT    = tostring(aws_elasticache_cluster.redis.port)
          NODE_ENV      = var.environment
        }

        runtime_environment_secrets = {
          DATABASE_PASSWORD = aws_secretsmanager_secret_version.db_password.arn
        }
      }
    }

    authentication_configuration {
      access_role_arn = aws_iam_role.apprunner_ecr.arn
    }

    auto_deployments_enabled = var.apprunner_auto_deployments_enabled
  }

  network_configuration {
    egress_configuration {
      egress_type       = "VPC"
      vpc_connector_arn = aws_apprunner_vpc_connector.main.arn
    }
  }

  instance_configuration {
    cpu               = var.apprunner_cpu
    memory            = var.apprunner_memory
    instance_role_arn = aws_iam_role.apprunner_instance.arn
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-apprunner"
    }
  )

  depends_on = [
    aws_iam_role_policy.apprunner_instance_secrets,
    aws_apprunner_vpc_connector.main
  ]
}
