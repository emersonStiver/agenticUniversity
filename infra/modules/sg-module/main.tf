resource "aws_security_group" "this" {
  for_each = var.services
  vpc_id   = var.vpc_id
  name     = "${each.key}-task"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_egress" {
  for_each          = aws_security_group.this
  security_group_id = each.value.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}