# ============================================================================
# Environment: demo
# ============================================================================

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "Existing VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the VPC Endpoint and ALB"
  type        = list(string)
}

variable "hosted_zone_id" {
  description = "Public Route 53 hosted zone ID"
  type        = string
}

variable "public_domain" {
  description = "Public domain for the public API Gateway"
  type        = string
}

variable "private_domain" {
  description = "Private domain for the private API Gateway"
  type        = string
}

locals {
  tags = {
    env       = "demo"
    managedby = "terraform"
    project   = "api-gateway-mock-dns-poc"
  }
}

module "main" {
  source = "../../infrastructure"

  project_prefix = "apigw-mock-dns-poc"
  aws_region     = var.aws_region
  vpc_id         = var.vpc_id
  subnet_ids     = var.subnet_ids
  hosted_zone_id = var.hosted_zone_id
  public_domain  = var.public_domain
  private_domain = var.private_domain
}

# ============================================================================
# Outputs
# ============================================================================

output "public_api_invoke_url" {
  value = module.main.public_api_invoke_url
}

output "private_api_invoke_url" {
  value = module.main.private_api_invoke_url
}

output "public_api_health_url" {
  value = module.main.public_api_health_url
}

output "private_api_health_url" {
  value = module.main.private_api_health_url
}

output "public_domain_health_url" {
  value = module.main.public_domain_health_url
}

output "private_domain_health_url" {
  value = module.main.private_domain_health_url
}

output "vpc_endpoint_id" {
  value = module.main.vpc_endpoint_id
}

output "vpc_endpoint_dns" {
  value = module.main.vpc_endpoint_dns
}

output "usage_instructions" {
  value = module.main.usage_instructions
}
