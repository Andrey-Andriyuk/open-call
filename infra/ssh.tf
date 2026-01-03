# SSH Key Pair for EC2 access

resource "tls_private_key" "jitsi" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "jitsi" {
  key_name   = "${local.name_prefix}-key"
  public_key = tls_private_key.jitsi.public_key_openssh
}

resource "local_file" "private_key" {
  content         = tls_private_key.jitsi.private_key_pem
  filename        = pathexpand("~/.ssh/${local.name_prefix}.pem")
  file_permission = "0600"
}
