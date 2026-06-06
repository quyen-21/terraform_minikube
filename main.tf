locals {
  name = "${var.project_name}-${random_id.suffix.hex}"

  common_tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
    Lab       = "minikube-alb"
  }
}

resource "random_id" "suffix" {
  byte_length = 3
}
