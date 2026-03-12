include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../../modules/ecs-service"
}

inputs = {
  region            = "us-east-1"
  cluster_name      = "tst"
  service_name      = "tst-app-us-east"
  desired_count     = 2
  container_image   = "nginx:latest"
  container_port    = 80
  health_check_path = "/"
}
