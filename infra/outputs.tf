output "aws_region" {
  description = "AWS region"
  value       = var.aws_region
}

output "environment" {
  description = "Environment name"
  value       = var.environment
}

output "jitsi_public_ip" {
  description = "Public IP address of Jitsi server"
  value       = aws_eip.jitsi.public_ip
}

output "jitsi_url" {
  description = "URL to access Jitsi Meet"
  value       = "https://${var.jitsi_subdomain}.${var.domain_name}"
}

output "turn_url" {
  description = "TURN server URL"
  value       = "${var.turn_subdomain}.${var.domain_name}"
}

output "route53_nameservers" {
  description = "Route53 nameservers - update these in GoDaddy"
  value       = aws_route53_zone.main.name_servers
}

output "ssh_command" {
  description = "SSH command to connect to the server"
  value       = "ssh -i ~/.ssh/${local.name_prefix}.pem ubuntu@${aws_eip.jitsi.public_ip}"
}

output "ssh_private_key_path" {
  description = "Path to SSH private key"
  value       = "~/.ssh/${local.name_prefix}.pem"
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.jitsi.id
}
