# DNS Configuration with Route53

resource "aws_route53_zone" "main" {
  name = var.domain_name

  tags = {
    Name = "${local.name_prefix}-zone"
  }
}

# A record for Jitsi Meet
resource "aws_route53_record" "jitsi" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "${var.jitsi_subdomain}.${var.domain_name}"
  type    = "A"
  ttl     = 300
  records = [aws_eip.jitsi.public_ip]
}

# A record for TURN server
resource "aws_route53_record" "turn" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "${var.turn_subdomain}.${var.domain_name}"
  type    = "A"
  ttl     = 300
  records = [aws_eip.jitsi.public_ip]
}
