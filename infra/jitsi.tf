# Jitsi Meet EC2 Instance

# Get latest Ubuntu 22.04 LTS AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Jitsi Meet EC2 instance
resource "aws_instance" "jitsi" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.jitsi.key_name
  vpc_security_group_ids = [aws_security_group.jitsi.id]
  subnet_id              = tolist(data.aws_subnets.default.ids)[0]

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = templatefile("${path.module}/templates/jitsi-install.sh.tpl", {
    jitsi_hostname = "${var.jitsi_subdomain}.${var.domain_name}"
    turn_hostname  = "${var.turn_subdomain}.${var.domain_name}"
    admin_email    = var.admin_email
  })

  tags = {
    Name = "${local.name_prefix}-jitsi"
  }

  lifecycle {
    ignore_changes = [ami]
  }
}

# Associate Elastic IP with the instance
resource "aws_eip_association" "jitsi" {
  instance_id   = aws_instance.jitsi.id
  allocation_id = aws_eip.jitsi.id
}
