# Remote state configuration
#
# Uncomment and configure after creating the S3 bucket and DynamoDB table.
# Run `tofu init` after uncommenting to migrate state.
#
# terraform {
#   backend "s3" {
#     bucket         = "open-call-tfstate"
#     key            = "infrastructure/terraform.tfstate"
#     region         = "eu-west-2"
#     profile        = "my-aws-account"
#     encrypt        = true
#     dynamodb_table = "open-call-tfstate-lock"
#   }
# }
