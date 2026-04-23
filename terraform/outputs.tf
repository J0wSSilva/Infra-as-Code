# =============================================================================
# TrackFlow — Outputs Terraform
# Checkpoint: `terraform output` deve mostrar os endpoints dos serviços
# =============================================================================

output "vpc_id" {
  description = "ID da VPC criada"
  value       = module.network.vpc_id
}

output "db_endpoint" {
  description = "Endpoint do PostgreSQL (RDS)"
  value       = module.compute.db_endpoint
}

output "redis_endpoint" {
  description = "Endpoint do Redis (ElastiCache)"
  value       = module.compute.redis_endpoint
}

output "s3_app_bucket" {
  description = "Nome do bucket S3 para artefatos da aplicação"
  value       = module.storage.app_bucket_name
}

output "s3_logs_bucket" {
  description = "Nome do bucket S3 para logs"
  value       = module.storage.logs_bucket_name
}

output "sqs_events_queue_url" {
  description = "URL da fila SQS para eventos de rastreamento"
  value       = module.storage.events_queue_url
}

output "ansible_vars" {
  description = "Variáveis para usar no inventário Ansible"
  value = {
    db_host    = module.compute.db_host
    db_port    = module.compute.db_port
    redis_host = module.compute.redis_host
    redis_port = module.compute.redis_port
  }
}
