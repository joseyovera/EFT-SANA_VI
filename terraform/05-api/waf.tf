# ------------------------------------------------------------
# AWS WAF (punto 4.7 de la propuesta)
# "AWS WAF protege API Gateway de ataques web comunes"
#
# Reglas:
#   1. Reglas comunes administradas por AWS (inyecciones, XSS, etc.)
#   2. Entradas maliciosas conocidas
#   3. Límite por IP: bloquea a quien haga más de 1000 pedidos en 5 minutos
# ------------------------------------------------------------

resource "aws_wafv2_web_acl" "api" {
  name        = "sanavi-waf-${var.iniciales}"
  description = "Protege la API de SanaVI"
  scope       = "REGIONAL"

  default_action {
    allow {}
  }

  rule {
    name     = "reglas-comunes-aws"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesCommonRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "reglas-comunes"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "entradas-maliciosas"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        vendor_name = "AWS"
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "entradas-maliciosas"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "limite-por-ip"
    priority = 3

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = 1000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "limite-por-ip"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "sanavi-waf"
    sampled_requests_enabled   = true
  }
}

# Conecta el WAF con la etapa v1 de la API
resource "aws_wafv2_web_acl_association" "api" {
  resource_arn = aws_api_gateway_stage.v1.arn
  web_acl_arn  = aws_wafv2_web_acl.api.arn
}
