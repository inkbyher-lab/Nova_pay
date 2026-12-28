resource "aws_vpc" "novapay_vpc" {
  cidr_block = "10.0.0.0/16"
}

resource "aws_internet_gateway" "internet_gateway" {
  vpc_id = aws_vpc.novapay_vpc.id
}

resource "aws_eip" "nat_eip" {
  domain = "vpc"
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.private_a.id

  lifecycle {
    ignore_changes = [tags, tags_all]
  }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.novapay_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.internet_gateway.id
  }
}

resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.novapay_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }
}

resource "aws_route_table_association" "private_a" {
  subnet_id      = aws_subnet.private_a.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_b" {
  subnet_id      = aws_subnet.private_b.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table" "db_rt" {
  vpc_id = aws_vpc.novapay_vpc.id
}

resource "aws_route_table_association" "db_a" {
  subnet_id      = aws_subnet.private_db_a.id
  route_table_id = aws_route_table.db_rt.id
}

resource "aws_route_table_association" "db_b" {
  subnet_id      = aws_subnet.private_db_b.id
  route_table_id = aws_route_table.db_rt.id
}


resource "aws_customer_gateway" "onprem" {
  bgp_asn    = 65000
  ip_address = "99.18.124.101"
  type       = "ipsec.1"

  lifecycle {
    ignore_changes = [tags, tags_all]
  }
}

resource "aws_vpn_gateway" "vgw" {
  vpc_id = aws_vpc.novapay_vpc.id

  lifecycle {
    ignore_changes = [tags, tags_all]
  }
}

resource "aws_vpn_connection" "site_to_site_vpn" {
  vpn_gateway_id      = aws_vpn_gateway.vgw.id
  customer_gateway_id = aws_customer_gateway.onprem.id
  type                = "ipsec.1"
  static_routes_only  = true

  lifecycle {
    ignore_changes = [tags, tags_all]
  }
}

resource "aws_vpn_connection_route" "onprem" {
  vpn_connection_id      = aws_vpn_connection.site_to_site_vpn.id
  destination_cidr_block = "192.168.0.0/16"
}

resource "aws_vpn_gateway_route_propagation" "private" {
  vpn_gateway_id = aws_vpn_gateway.vgw.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_lb" "web_lb" {
  name               = "nova-ALB"
  internal           = false
  subnets            = [aws_subnet.public_a.id, aws_subnet.private_a.id, aws_subnet.private_b.id]
  security_groups    = [aws_security_group.alb_sg.id]
  load_balancer_type = "application"

  enable_deletion_protection = false

  access_logs {
    bucket  = aws_s3_bucket.alb_logs.id
    enabled = true
  }
}

resource "aws_lb_listener" "lb_listener" {
  load_balancer_arn = aws_lb.web_lb.arn
  port              = "443"
  protocol          = "HTTPS"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.target_groups.arn
  }
}

resource "aws_lb_target_group" "target_groups" {
  name        = "web-lb-tg"
  target_type = "instance"
  port        = "443"
  protocol    = "HTTPS"
  vpc_id      = aws_vpc.novapay_vpc.id
}