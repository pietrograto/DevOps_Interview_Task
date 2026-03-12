variable "region" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "service_name" {
  type = string
}

variable "desired_count" {
  type    = number
  default = 2
}

variable "container_image" {
  type        = string
  description = "Docker image to run in the ECS cluster"
}

variable "container_port" {
  type        = number
  default     = 80
  description = "Port exposed by the docker image"
}

variable "health_check_path" {
  type        = string
  default     = "/"
  description = "Health check path for the ALB target group"
}