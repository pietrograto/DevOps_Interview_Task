# terragrunt.hcl

remote_state { 
    backend = "s3"

    config = {
        bucket = "nordlayer-terraform-state"
        key    = "${path_relative_to_include()}/terraform.tfstate"
        region = "eu-north-1"
        encrypt = true
        dynamodb_table = "terraform-locks"
    }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = var.region
}
EOF
}