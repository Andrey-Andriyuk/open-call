provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project     = "open-call"
      Environment = var.environment
      ManagedBy   = "opentofu"
    }
  }
}
