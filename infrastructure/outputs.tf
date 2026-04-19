# ============================================================================
# Outputs
# ============================================================================

output "public_api_invoke_url" {
  description = "Public API Gateway invoke URL"
  value       = aws_api_gateway_stage.apis["public"].invoke_url
}

output "private_api_invoke_url" {
  description = "Private API Gateway invoke URL"
  value       = aws_api_gateway_stage.apis["private"].invoke_url
}

output "public_api_health_url" {
  description = "Full /health endpoint URL for the public API"
  value       = "${aws_api_gateway_stage.apis["public"].invoke_url}/health"
}

output "private_api_health_url" {
  description = "Full /health endpoint URL for the private API"
  value       = "${aws_api_gateway_stage.apis["private"].invoke_url}/health"
}

output "public_domain_health_url" {
  description = "URL via public custom domain"
  value       = "https://${var.public_domain}/${var.stage_name}/health"
}

output "private_domain_health_url" {
  description = "URL via private custom domain (accessible only via VPN)"
  value       = "https://${var.private_domain}/${var.stage_name}/health"
}

output "vpc_endpoint_id" {
  description = "VPC Endpoint ID for execute-api"
  value       = aws_vpc_endpoint.execute_api.id
}

output "vpc_endpoint_dns" {
  description = "VPC Endpoint DNS name"
  value       = aws_vpc_endpoint.execute_api.dns_entry[0]["dns_name"]
}

output "usage_instructions" {
  description = "Usage instructions"
  value       = <<-EOT
  ============================================================
  API Gateway Mock DNS PoC - Deployed!
  ============================================================

  Public API (accessible from anywhere):
    curl https://${var.public_domain}/${var.stage_name}/health

  Private API (accessible only via VPN/VPC):
    curl https://${var.private_domain}/${var.stage_name}/health

  Both commands work with a clean curl (valid TLS).
  ============================================================
  EOT
}
