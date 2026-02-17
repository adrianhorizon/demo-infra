resource "aws_iam_role" "apprunner_access" {
  name = "${var.name_prefix}-apprunner-access-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "build.apprunner.amazonaws.com"
        }
      }
    ]
  })
}

# Política administrada que App Runner exige para acceder a ECR (evita "Invalid Access Role")
resource "aws_iam_role_policy_attachment" "apprunner_access_ecr" {
  role       = aws_iam_role.apprunner_access.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSAppRunnerServicePolicyForECRAccess"
}

resource "aws_iam_role" "apprunner_instance" {
  name = "${var.name_prefix}-apprunner-instance-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "tasks.apprunner.amazonaws.com"
        }
      }
    ]
  })
}

# Autoscaling: min/max instancias (min = capacidad reservada). Nombre máx. 32 caracteres.
resource "aws_apprunner_auto_scaling_configuration_version" "main" {
  auto_scaling_configuration_name = "${var.name_prefix}-asc"

  max_concurrency = 100
  max_size        = var.max_instances
  min_size        = var.min_instances

  tags = {
    Name = "${var.name_prefix}-asc"
  }
}

resource "aws_apprunner_vpc_connector" "main" {
  vpc_connector_name = "${var.name_prefix}-connector"
  subnets            = var.private_subnet_ids
  security_groups    = [var.vpc_connector_sg_id]

  tags = {
    Name = "${var.name_prefix}-connector"
  }
}

resource "aws_apprunner_service" "app" {
  service_name = var.service_name

  source_configuration {
    authentication_configuration {
      access_role_arn = aws_iam_role.apprunner_access.arn
    }
    image_repository {
      image_identifier      = "${var.ecr_repository_url}:${var.image_tag}"
      image_repository_type = "ECR"

      image_configuration {
        port = tostring(var.app_port)
        runtime_environment_variables = {
          NODE_ENV     = "production"
          PORT         = tostring(var.app_port)
          DB_HOST      = var.db_host
          DB_PORT      = tostring(var.db_port)
          DB_USERNAME  = var.db_username
          DB_PASSWORD  = var.db_password
          DB_DATABASE  = var.db_name
          DATABASE_URL = "postgresql://${var.db_username}:${replace(replace(replace(replace(var.db_password, "%", "%%"), "@", "%40"), ":", "%3A"), "/", "%2F")}@${var.db_host}:${var.db_port}/${var.db_name}"
        }
      }
    }
    auto_deployments_enabled = var.auto_deployments_enabled
  }

  instance_configuration {
    cpu               = var.cpu
    memory            = var.memory
    instance_role_arn = aws_iam_role.apprunner_instance.arn
  }

  network_configuration {
    egress_configuration {
      egress_type       = "VPC"
      vpc_connector_arn = aws_apprunner_vpc_connector.main.arn
    }
  }

  health_check_configuration {
    protocol            = "HTTP"
    path                = var.health_check_path
    interval            = 10
    timeout             = 5
    healthy_threshold   = 1
    unhealthy_threshold = 5
  }

  auto_scaling_configuration_arn = aws_apprunner_auto_scaling_configuration_version.main.arn

  tags = {
    Name = "${var.name_prefix}-service"
  }

  depends_on = [aws_iam_role_policy_attachment.apprunner_access_ecr]
}
