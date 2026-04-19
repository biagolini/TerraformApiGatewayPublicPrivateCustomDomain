# ============================================================================
# ALB Internal - Proxy for Private API Gateway
# ============================================================================
# The ALB receives HTTPS requests on the custom domain, rewrites the Host
# header to the API Gateway execute-api hostname, and forwards to the VPC
# Endpoint ENI IPs. This allows clean `curl https://domain/path` without
# -k or -H flags.
# ============================================================================

# ============================================================================
# Data - VPC Endpoint ENI IPs
# ============================================================================

data "aws_network_interface" "vpce" {
  for_each = toset(aws_vpc_endpoint.execute_api.network_interface_ids)
  id       = each.value
}

# ============================================================================
# Security Group - ALB
# ============================================================================

resource "aws_security_group" "alb" {
  name        = "${var.project_prefix}-alb-sg"
  description = "Allow HTTPS inbound for internal ALB"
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
    Name = "${var.project_prefix}-alb-sg"
  }
}

# ============================================================================
# ALB
# ============================================================================

resource "aws_lb" "private" {
  name               = "${var.project_prefix}-alb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.subnet_ids

  tags = {
    Name = "${var.project_prefix}-alb"
  }
}

# ============================================================================
# Target Group - VPC Endpoint IPs
# ============================================================================

resource "aws_lb_target_group" "vpce" {
  name        = "${var.project_prefix}-vpce-tg"
  port        = 443
  protocol    = "HTTPS"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    protocol            = "HTTPS"
    path                = "/"
    port                = "443"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    matcher             = "200-403"
  }

  tags = {
    Name = "${var.project_prefix}-vpce-tg"
  }
}

resource "aws_lb_target_group_attachment" "vpce" {
  for_each = data.aws_network_interface.vpce

  target_group_arn = aws_lb_target_group.vpce.arn
  target_id        = each.value.private_ip
  port             = 443
}

# ============================================================================
# Listener - HTTPS
# ============================================================================

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.private.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = aws_acm_certificate_validation.main.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.vpce.arn
  }

  tags = {
    Name = "${var.project_prefix}-alb-listener"
  }
}
