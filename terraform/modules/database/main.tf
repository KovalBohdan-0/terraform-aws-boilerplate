# modules/database/main.tf
# RDS PostgreSQL and Secrets Manager

resource "aws_db_subnet_group" "main" {
  name        = "${var.resource_prefix}-db-subnet-group"
  description = "Subnet group for RDS PostgreSQL"
  subnet_ids  = var.private_subnet_ids

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-db-subnet-group"
    }
  )
}

resource "aws_db_instance" "postgres" {
  identifier = "${var.resource_prefix}-db"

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
  vpc_security_group_ids = [var.db_security_group_id]
  publicly_accessible    = false

  # Backup and maintenance
  skip_final_snapshot             = var.db_skip_final_snapshot
  final_snapshot_identifier       = var.db_skip_final_snapshot ? null : "${var.resource_prefix}-final-snapshot"
  deletion_protection             = var.db_deletion_protection
  backup_retention_period         = var.environment == "prod" ? 30 : 7
  backup_window                   = "03:00-04:00"
  maintenance_window              = "mon:04:00-mon:05:00"
  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-postgres"
    }
  )

  depends_on = [aws_db_subnet_group.main]
}

# Secrets Manager for database password
resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${var.resource_prefix}/db-password"
  recovery_window_in_days = var.environment == "prod" ? 30 : (var.environment == "staging" ? 7 : 0)

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-db-password-secret"
    }
  )
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = var.db_password
}
