output "app_bucket_name" {
  value = aws_s3_bucket.app.bucket
}

output "logs_bucket_name" {
  value = aws_s3_bucket.logs.bucket
}

output "events_queue_url" {
  value = aws_sqs_queue.events.url
}

output "events_dlq_url" {
  value = aws_sqs_queue.events_dlq.url
}
