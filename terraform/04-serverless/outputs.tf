# ------------------------------------------------------------
# Salidas de la capa serverless
# ------------------------------------------------------------

output "funciones_lambda" {
  description = "Nombres de las 5 funciones Lambda"
  value       = [for f in aws_lambda_function.funciones : f.function_name]
}

output "arn_funciones" {
  description = "ARN de cada función (los usa API Gateway en la capa 05)"
  value       = { for k, f in aws_lambda_function.funciones : k => f.arn }
}

output "topico_pacientes" {
  description = "Tópico SNS de avisos a pacientes"
  value       = aws_sns_topic.pacientes.arn
}

output "topico_farmacia" {
  description = "Tópico SNS de alertas a farmacia"
  value       = aws_sns_topic.farmacia.arn
}

output "cola_reintentos" {
  description = "Cola SQS de reintentos"
  value       = aws_sqs_queue.reintentos.url
}
