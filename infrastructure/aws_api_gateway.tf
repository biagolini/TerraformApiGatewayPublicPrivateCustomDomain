# ============================================================================
# API Gateway - REST APIs (Public + Private)
# ============================================================================

resource "aws_api_gateway_rest_api" "apis" {
  for_each = local.apis

  name        = each.value.name
  description = "API Gateway ${each.key} - Mock DNS PoC"

  endpoint_configuration {
    types            = [each.value.endpoint_type]
    vpc_endpoint_ids = each.value.endpoint_type == "PRIVATE" ? [aws_vpc_endpoint.execute_api.id] : null
  }

  tags = {
    Name = each.value.name
  }
}

# ============================================================================
# Resource Policy - Private API (allow only from VPC Endpoint)
# ============================================================================

resource "aws_api_gateway_rest_api_policy" "private" {
  rest_api_id = aws_api_gateway_rest_api.apis["private"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = "execute-api:Invoke"
      Resource  = "${aws_api_gateway_rest_api.apis["private"].execution_arn}/*"
      Condition = {
        StringEquals = {
          "aws:sourceVpce" = aws_vpc_endpoint.execute_api.id
        }
      }
    }]
  })
}

# ============================================================================
# Resources - /health
# ============================================================================

resource "aws_api_gateway_resource" "health" {
  for_each = local.apis

  rest_api_id = aws_api_gateway_rest_api.apis[each.key].id
  parent_id   = aws_api_gateway_rest_api.apis[each.key].root_resource_id
  path_part   = "health"
}

# ============================================================================
# Methods + Mock Integrations
# ============================================================================

resource "aws_api_gateway_method" "health" {
  for_each = local.apis

  rest_api_id   = aws_api_gateway_rest_api.apis[each.key].id
  resource_id   = aws_api_gateway_resource.health[each.key].id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "health" {
  for_each = local.apis

  rest_api_id = aws_api_gateway_rest_api.apis[each.key].id
  resource_id = aws_api_gateway_resource.health[each.key].id
  http_method = aws_api_gateway_method.health[each.key].http_method
  type        = "MOCK"

  request_templates = {
    "application/json" = "{\"statusCode\": 200}"
  }
}

resource "aws_api_gateway_method_response" "health" {
  for_each = local.apis

  rest_api_id = aws_api_gateway_rest_api.apis[each.key].id
  resource_id = aws_api_gateway_resource.health[each.key].id
  http_method = aws_api_gateway_method.health[each.key].http_method
  status_code = "200"

  response_models = {
    "application/json" = "Empty"
  }
}

resource "aws_api_gateway_integration_response" "health" {
  for_each = local.apis

  rest_api_id = aws_api_gateway_rest_api.apis[each.key].id
  resource_id = aws_api_gateway_resource.health[each.key].id
  http_method = aws_api_gateway_method.health[each.key].http_method
  status_code = aws_api_gateway_method_response.health[each.key].status_code

  response_templates = {
    "application/json" = "{\"status\": \"ok\"}"
  }
}

# ============================================================================
# Deployment + Stage
# ============================================================================

resource "aws_api_gateway_deployment" "apis" {
  for_each = local.apis

  rest_api_id = aws_api_gateway_rest_api.apis[each.key].id

  triggers = {
    redeployment = sha256(jsonencode([
      aws_api_gateway_method.health[each.key],
      aws_api_gateway_integration.health[each.key],
      each.key == "private" ? aws_api_gateway_rest_api_policy.private : null,
    ]))
  }

  depends_on = [
    aws_api_gateway_integration.health,
    aws_api_gateway_integration_response.health,
  ]

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "apis" {
  for_each = local.apis

  stage_name    = var.stage_name
  rest_api_id   = aws_api_gateway_rest_api.apis[each.key].id
  deployment_id = aws_api_gateway_deployment.apis[each.key].id

  tags = {
    Name = "${each.value.name}-${var.stage_name}"
  }
}

# ============================================================================
# Custom Domain Name - Public API
# ============================================================================

resource "aws_api_gateway_domain_name" "public" {
  domain_name              = var.public_domain
  regional_certificate_arn = aws_acm_certificate_validation.main.certificate_arn

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = {
    Name = "${var.project_prefix}-domain-public"
  }
}

resource "aws_api_gateway_base_path_mapping" "public" {
  api_id      = aws_api_gateway_rest_api.apis["public"].id
  stage_name  = aws_api_gateway_stage.apis["public"].stage_name
  domain_name = aws_api_gateway_domain_name.public.domain_name
  base_path   = var.stage_name
}

# ============================================================================
# Custom Domain Name - Private API
# ============================================================================

resource "aws_api_gateway_domain_name" "private" {
  domain_name     = var.private_domain
  certificate_arn = aws_acm_certificate_validation.main.certificate_arn

  endpoint_configuration {
    types = ["PRIVATE"]
  }

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = "execute-api:Invoke"
      Resource  = "*"
      Condition = {
        StringEquals = {
          "aws:sourceVpce" = aws_vpc_endpoint.execute_api.id
        }
      }
    }]
  })

  tags = {
    Name = "${var.project_prefix}-domain-private"
  }
}

resource "aws_api_gateway_base_path_mapping" "private" {
  api_id         = aws_api_gateway_rest_api.apis["private"].id
  stage_name     = aws_api_gateway_stage.apis["private"].stage_name
  domain_name    = aws_api_gateway_domain_name.private.domain_name
  domain_name_id = aws_api_gateway_domain_name.private.domain_name_id
  base_path      = var.stage_name
}

resource "aws_api_gateway_domain_name_access_association" "private" {
  access_association_source      = aws_vpc_endpoint.execute_api.id
  access_association_source_type = "VPCE"
  domain_name_arn                = aws_api_gateway_domain_name.private.arn

  tags = {
    Name = "${var.project_prefix}-domain-access-private"
  }
}
