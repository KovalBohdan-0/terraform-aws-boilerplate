# modules/apprunner/outputs.tf

output "apprunner_service_url" {
  description = "AppRunner service public URL"
  value       = "https://${aws_apprunner_service.app.service_url}"
}

output "apprunner_service_arn" {
  description = "AppRunner service ARN"
  value       = aws_apprunner_service.app.arn
}

output "apprunner_service_id" {
  description = "AppRunner service ID"
  value       = aws_apprunner_service.app.service_id
}
