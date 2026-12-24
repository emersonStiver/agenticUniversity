resource "aws_cloudfront_vpc_origin" "cf-alb-conenction" {
  vpc_origin_endpoint_config {
    name                   = "cf-alb-conenction"
    arn                    = aws_lb.this.arn
    https_port             = 445
    http_port              = 80
    origin_protocol_policy = "http-only"
    origin_ssl_protocols {
      items    = ["TLSV1.2"]
      quantity = 1
    }
  }
}

data "aws_security_group" "vpc-origin-sg" {
  vpc_id = var.vpc_id
  filter {
    name   = "group-name"
    values = ["CloudFront-VPCOrigins-Service-SG"]
  }
}

resource "aws_security_group" "alb_sg" {
  vpc_id      = var.vpc_id
  description = "Security group for the ALB"
}

resource "aws_security_group_rule" "cf-only-ingress" {
  security_group_id        = aws_security_group.alb_sg.id
  from_port                = 443
  to_port                  = 443
  type                     = "ingress"
  protocol                 = "tcp"
  source_security_group_id = data.aws_security_group.vpc-origin-sg.id
}

resource "aws_security_group_rule" "vpc-cidr-egress" {
  security_group_id = aws_security_group.alb_sg.id
  type              = "egress"
  to_port           = 80
  from_port         = 80
  protocol          = "tcp"
  cidr_blocks       = ["10.0.0.0/16"]
}

# ----------------------------------------------- APPLICATION LOAD BALANCER -----------------------------------------------
resource "aws_lb" "this" {
  name               = "alb"
  load_balancer_type = "application"
  subnets            = var.subnets
  internal           = true
  security_groups    = [aws_security_group.alb_sg.id]
  enable_http2       = true
  idle_timeout       = 60
  ip_address_type    = "ipv4"
}

resource "aws_lb_listener" "this" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn
  alpn_policy       = "HTTP2"

  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = "Hello, World!"
      status_code  = "200"
    }
  }

}