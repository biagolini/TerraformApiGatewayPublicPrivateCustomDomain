# ============================================================================
# Route 53 - DNS Records
# ============================================================================

# Public API: CNAME → API Gateway Custom Domain Name
resource "aws_route53_record" "public" {
  zone_id = var.hosted_zone_id
  name    = var.public_domain
  type    = "A"

  alias {
    name                   = aws_api_gateway_domain_name.public.regional_domain_name
    zone_id                = aws_api_gateway_domain_name.public.regional_zone_id
    evaluate_target_health = false
  }
}

# Private API: CNAME → Internal ALB
resource "aws_route53_record" "private" {
  zone_id = var.hosted_zone_id
  name    = var.private_domain
  type    = "A"

  alias {
    name                   = aws_lb.private.dns_name
    zone_id                = aws_lb.private.zone_id
    evaluate_target_health = true
  }
}
