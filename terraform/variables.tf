# =============================================================================
# TrackFlow — Variáveis Terraform
# =============================================================================

variable "aws_region" {
  description = "Região AWS (MiniStack usa us-east-1 por padrão)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nome do projeto — usado como prefixo em todos os recursos"
  type        = string
  default     = "trackflow"
}

variable "environment" {
  description = "Ambiente: dev | staging | prod"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment deve ser dev, staging ou prod."
  }
}

variable "vpc_cidr" {
  description = "CIDR block da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "db_password" {
  description = "Senha do banco PostgreSQL. Passe via: export TF_VAR_db_password='sua-senha'"
  type        = string
  sensitive   = true
  # Sem default — obriga a passar explicitamente via env var ou -var
}
