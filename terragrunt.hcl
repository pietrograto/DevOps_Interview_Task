remote_state { 
    backend = "s3"

    config = {
        bucket = "my-terraform-state-file-bucket"
        key    = "${path_relative_to_include()}/terraform.tfstate"
        region = "eu-central-1"
        encrypt = true
        dynamodb_table = "terraform-lock"
    }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite"
  contents  = <<EOF
provider "aws" {
  region = "eu-central-1"
}
EOF
}