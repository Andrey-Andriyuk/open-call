# Network resources

# Use default VPC for simplicity
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Elastic IP for consistent addressing
resource "aws_eip" "jitsi" {
  domain = "vpc"

  tags = {
    Name = "${local.name_prefix}-eip"
  }
}
