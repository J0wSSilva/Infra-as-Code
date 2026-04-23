# =============================================================================
# TrackFlow — Terraform Root
# Provisiona infraestrutura no MiniStack (emulador AWS local na porta 4566)
# Para usar na AWS real: remova os `endpoints {}` e as flags skip_*
# =============================================================================

terraform {
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # State remoto no S3 do MiniStack (equivale ao S3 backend na AWS real)
  backend "s3" {
    bucket = "trackflow-terraform-state"
    key    = "trackflow/terraform.tfstate"
    region = "us-east-1"

    access_key = "test"
    secret_key = "test"

    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
    use_path_style              = true

    endpoints = {
      s3 = "http://localhost:4566"
    }
  }
}

provider "aws" {
  region                      = var.aws_region
  access_key                  = "test"
  secret_key                  = "test"
  s3_use_path_style           = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  # Aponta todos os serviços para o MiniStack local
  endpoints {
    ec2            = "http://localhost:4566"
    s3             = "http://localhost:4566"
    rds            = "http://localhost:4566"
    elasticache    = "http://localhost:4566"
    sqs            = "http://localhost:4566"
    sns            = "http://localhost:4566"
    iam            = "http://localhost:4566"
    sts            = "http://localhost:4566"
    secretsmanager = "http://localhost:4566"
    ssm            = "http://localhost:4566"
    logs           = "http://localhost:4566"
    cloudwatch     = "http://localhost:4566"
    ecr            = "http://localhost:4566"
    ecs            = "http://localhost:4566"
    eks            = "http://localhost:4566"
  }
}

# --- Módulo de Rede (VPC, subnets, security groups) ---
module "network" {
  source = "./modules/network"

  project_name = var.project_name
  environment  = var.environment
  vpc_cidr     = var.vpc_cidr
}

# --- Módulo de Compute (RDS PostgreSQL + ElastiCache Redis) ---
module "compute" {
  source = "./modules/compute"

  project_name       = var.project_name
  environment        = var.environment
  vpc_id             = module.network.vpc_id
  private_subnet_ids = module.network.private_subnet_ids
  db_sg_id           = module.network.db_sg_id
  db_password        = var.db_password
}

# --- Módulo de Storage (S3 buckets) ---
module "storage" {
  source = "./modules/storage"

  project_name = var.project_name
  environment  = var.environment
}
