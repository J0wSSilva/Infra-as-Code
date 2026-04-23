# =============================================================================
# Módulo: storage
# Cria S3 buckets para artefatos/logs e SQS para eventos de rastreamento
# =============================================================================

# Bucket para artefatos da aplicação (imagens Docker, configs)
resource "aws_s3_bucket" "app" {
  bucket = "${var.project_name}-app-${var.environment}"
  tags   = { Name = "${var.project_name}-app-${var.environment}", Environment = var.environment }
}

# Bucket para logs centralizados
resource "aws_s3_bucket" "logs" {
  bucket = "${var.project_name}-logs-${var.environment}"
  tags   = { Name = "${var.project_name}-logs-${var.environment}", Environment = var.environment }
}

# Fila SQS para eventos de localização (alta throughput)
resource "aws_sqs_queue" "events" {
  name                       = "${var.project_name}-events-${var.environment}"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 86400 # 1 dia

  tags = { Environment = var.environment }
}

# Dead Letter Queue — mensagens que falharam 3x vão aqui para análise
resource "aws_sqs_queue" "events_dlq" {
  name                      = "${var.project_name}-events-dlq-${var.environment}"
  message_retention_seconds = 604800 # 7 dias

  tags = { Environment = var.environment }
}

# Parâmetro SSM com a URL da fila (a aplicação lê daqui em vez de hardcode)
resource "aws_ssm_parameter" "sqs_url" {
  name  = "/${var.project_name}/${var.environment}/sqs/events-url"
  type  = "String"
  value = aws_sqs_queue.events.url
}
