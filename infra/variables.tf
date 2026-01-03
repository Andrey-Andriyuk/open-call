variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "eu-west-2"
}

variable "aws_profile" {
  description = "AWS CLI profile to use"
  type        = string
  default     = "my-aws-account"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "open-call"
}

variable "domain_name" {
  description = "Root domain name"
  type        = string
  default     = "andriiuk.com"
}

variable "jitsi_subdomain" {
  description = "Subdomain for Jitsi Meet"
  type        = string
  default     = "meet"
}

variable "turn_subdomain" {
  description = "Subdomain for TURN server"
  type        = string
  default     = "turn"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "admin_email" {
  description = "Email for Let's Encrypt SSL certificates"
  type        = string
  default     = "admin@andriiuk.com"
}
