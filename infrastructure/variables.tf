# ============================================================================
# Variables
# ============================================================================

variable "project_prefix" {
  description = "Project identifier prefix for all resource names"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "Existing VPC ID for the VPC Endpoint"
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
  description = "Public domain for the public API Gateway (e.g., pocapi.demo.corp.com)"
  type        = string
}

variable "private_domain" {
  description = "Private domain for the private API Gateway (e.g., pocapi.internal.demo.corp.com)"
  type        = string
}

variable "stage_name" {
  description = "API Gateway stage name"
  type        = string
  default     = "v1"
}

variable "vpce_allowed_cidrs" {
  description = "CIDRs allowed in the VPC Endpoint and ALB security groups (port 443)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
