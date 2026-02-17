terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }

  # Opcional: backend remoto por ambiente
  # backend "s3" {
  #   bucket         = "tu-bucket-terraform-state"
  #   key            = "users-microservice/${terraform.workspace}/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
  account_id  = data.aws_caller_identity.current.account_id
  region      = data.aws_region.current.name
  az_names    = slice(data.aws_availability_zones.available.names, 0, 2)
}

# ------------------------------------------------------------------------------
# Módulo VPC
# ------------------------------------------------------------------------------
module "vpc" {
  source = "./modules/vpc"

  name_prefix          = local.name_prefix
  vpc_cidr             = "10.0.0.0/16"
  availability_zones   = local.az_names
  public_subnet_cidrs  = ["10.0.0.0/24", "10.0.1.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
  enable_nat_gateway   = true
}

# ------------------------------------------------------------------------------
# Módulo Security Groups
# ------------------------------------------------------------------------------
module "security_groups" {
  source = "./modules/security_groups"

  name_prefix = local.name_prefix
  vpc_id      = module.vpc.vpc_id
}

# ------------------------------------------------------------------------------
# Módulo RDS (PostgreSQL)
# ------------------------------------------------------------------------------
module "rds" {
  source = "./modules/rds"

  name_prefix        = local.name_prefix
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.security_groups.rds_sg_id]

  username = var.db_username
  password = var.db_password
  db_name  = "users_db"

  instance_class          = var.environment == "prod" ? "db.t3.small" : "db.t3.micro"
  multi_az                = var.environment == "prod"
  skip_final_snapshot     = var.environment != "prod"
  deletion_protection     = var.environment == "prod"
  backup_retention_period = 7
}

# ------------------------------------------------------------------------------
# Módulo ECR
# ------------------------------------------------------------------------------
module "ecr" {
  source = "./modules/ecr"

  # Nombre alineado con GitHub Actions: repo-name-env (ej. demo-infra-dev)
  repository_name    = "${var.project_name}-${var.environment}"
  keep_last_n_images = 5
  scan_on_push       = true
}

# ------------------------------------------------------------------------------
# Build y push de la imagen Docker al ECR (todo en uno con terraform apply)
# Requiere: Docker y AWS CLI en la máquina donde se ejecuta terraform apply.
# Desactiva con push_image_on_apply = false si solo quieres crear infra (ej. en CI).
# ------------------------------------------------------------------------------
resource "null_resource" "docker_build_push" {
  count = var.push_image_on_apply ? 1 : 0

  triggers = {
    ecr_url   = module.ecr.repository_url
    image_tag = var.app_image_tag
    # Vuelve a ejecutar si cambia el Dockerfile
    dockerfile = filemd5("${path.module}/../Dockerfile")
  }

  provisioner "local-exec" {
    command = <<-EOT
      set -e
      REPO_ROOT="${path.module}/.."
      cd "$REPO_ROOT"
      echo "→ Login en ECR..."
      aws ecr get-login-password --region ${var.aws_region} | docker login --username AWS --password-stdin ${local.ecr_registry}
      echo "→ Construyendo imagen (linux/amd64 para App Runner)..."
      docker build --platform linux/amd64 -t ${module.ecr.repository_url}:${var.app_image_tag} -t ${module.ecr.repository_url}:latest .
      echo "→ Subiendo a ECR..."
      docker push ${module.ecr.repository_url}:${var.app_image_tag}
      docker push ${module.ecr.repository_url}:latest
      echo "✓ Imagen subida"
    EOT
    environment = {
      AWS_DEFAULT_REGION = var.aws_region
    }
  }

  depends_on = [module.ecr]
}

locals {
  ecr_registry = regex("^[^/]+", module.ecr.repository_url)
}

# ------------------------------------------------------------------------------
# Módulo App Runner
# ------------------------------------------------------------------------------
module "apprunner" {
  source = "./modules/apprunner"

  name_prefix         = local.name_prefix
  service_name        = "${var.project_name}-${var.environment}" # Alineado con GitHub Actions: repo-name-env
  ecr_repository_url  = module.ecr.repository_url
  image_tag           = var.app_image_tag
  app_port            = var.app_port
  private_subnet_ids  = module.vpc.private_subnet_ids
  vpc_connector_sg_id = module.security_groups.apprunner_sg_id

  db_host     = module.rds.endpoint
  db_port     = module.rds.port
  db_username = module.rds.username
  db_password = var.db_password
  db_name     = module.rds.db_name

  min_instances            = var.apprunner_min_instances
  max_instances            = var.apprunner_max_instances
  auto_deployments_enabled = false

  depends_on = [
    module.rds,
    null_resource.docker_build_push
  ]
}
