# modules/apprunner/main.tf
# AppRunner service with VPC integration and IAM roles

# IAM role for AppRunner to pull images from ECR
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
  name               = "${var.resource_prefix}-apprunner-ecr-role"
  assume_role_policy = data.aws_iam_policy_document.apprunner_ecr_assume_role.json

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-apprunner-ecr-role"
    }
  )
}

resource "aws_iam_role_policy_attachment" "apprunner_ecr" {
  role       = aws_iam_role.apprunner_ecr.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess"
}

# IAM role for AppRunner instance to access Secrets Manager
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
  name               = "${var.resource_prefix}-apprunner-instance-role"
  assume_role_policy = data.aws_iam_policy_document.apprunner_instance_assume_role.json

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-apprunner-instance-role"
    }
  )
}

resource "aws_iam_role_policy" "apprunner_instance_secrets" {
  name = "${var.resource_prefix}-apprunner-instance-secrets"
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
          var.secrets_manager_secret_arn
        ]
      }
    ]
  })
}

# VPC Connector for AppRunner
resource "aws_apprunner_vpc_connector" "main" {
  vpc_connector_name = "${var.resource_prefix}-vpc-connector"
  subnets            = var.private_subnet_ids
  security_groups    = [var.apprunner_security_group_id]

  tags = merge(
    var.common_tags,
    {
      Name = "${var.resource_prefix}-vpc-connector"
    }
  )
}

# AppRunner service
resource "aws_apprunner_service" "app" {
  service_name = "${var.resource_prefix}-service"

  source_configuration {
    image_repository {
      image_identifier      = var.app_image_uri
      image_repository_type = "ECR"

      image_configuration {
        port = tostring(var.app_port)

        runtime_environment_variables = {
          DATABASE_HOST = var.db_host
          DATABASE_PORT = tostring(var.db_port)
          DATABASE_NAME = var.db_name
          DATABASE_USER = var.db_username
          REDIS_HOST    = var.redis_host
          REDIS_PORT    = var.redis_port
          NODE_ENV      = var.environment
        }

        runtime_environment_secrets = {
          DATABASE_PASSWORD = var.secrets_manager_secret_arn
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
    var.common_tags,
    {
      Name = "${var.resource_prefix}-apprunner"
    }
  )

  depends_on = [
    aws_iam_role_policy.apprunner_instance_secrets,
    aws_apprunner_vpc_connector.main
  ]
}
