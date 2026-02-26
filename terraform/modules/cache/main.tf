# modules/cache/main.tf
# ElastiCache Redis cluster

resource "aws_elasticache_subnet_group" "redis" {
  name        = "${var.resource_prefix}-redis-subnet-group"
  description = "Subnet group for ElastiCache Redis"
  subnet_ids  = var.private_subnet_ids

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-redis-subnet-group"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_elasticache_cluster" "redis" {
  cluster_id = "${var.resource_prefix}-redis"

  engine               = "redis"
  engine_version       = var.redis_engine_version
  node_type            = var.redis_node_type
  num_cache_nodes      = var.redis_num_cache_nodes
  parameter_group_name = "default.redis7"
  port                 = 6379

  subnet_group_name  = aws_elasticache_subnet_group.redis.name
  security_group_ids = [var.redis_security_group_id]

  # Maintenance
  maintenance_window     = "mon:05:00-mon:06:00"
  notification_topic_arn = null

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-redis"
    }
  )

  depends_on = [aws_elasticache_subnet_group.redis]
}
