# ============================================================================
# VPC Endpoint - execute-api (for Private API Gateway)
# ============================================================================

resource "aws_security_group" "vpce" {
  name        = "${var.project_prefix}-vpce-sg"
  description = "Allow HTTPS inbound for API Gateway VPC Endpoint"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS inbound"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.vpce_allowed_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_prefix}-vpce-sg"
  }
}

resource "aws_vpc_endpoint" "execute_api" {
  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.execute-api"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = false
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.vpce.id]

  tags = {
    Name = "${var.project_prefix}-vpce-execute-api"
  }
}
