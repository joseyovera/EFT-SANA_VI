# ------------------------------------------------------------
# Salidas de la capa API
# ------------------------------------------------------------

output "url_api" {
  description = "Dirección base de la API (HTTPS)"
  value       = aws_api_gateway_stage.v1.invoke_url
}

output "rutas_funciones" {
  description = "Rutas para activar las funciones a pedido (POST)"
  value       = [for k, v in local.rutas_funciones : "${aws_api_gateway_stage.v1.invoke_url}/funciones/${k}"]
}

output "autorizador_activo" {
  description = "¿La API exige token? (true cuando url_keycloak tiene valor)"
  value       = local.usar_autorizador
}

output "rutas_cluster_activas" {
  description = "¿Las rutas al clúster están activas? (true cuando url_alb_publico tiene valor)"
  value       = local.usar_alb
}
