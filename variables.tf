variable "project_name" {
  description = "Project name prefix for AWS resources."
  type        = string
  default     = "minikube-alb-lab"
}

variable "aws_region" {
  description = "AWS region."
  type        = string
  default     = "ap-southeast-1"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Two public subnet CIDRs for ALB."
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "instance_type" {
  description = "EC2 instance type. t3.micro is used for Free Tier compatibility, though t3.medium is recommended for stable minikube if allowed."
  type        = string
  default     = "t3.micro"
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed to SSH to EC2. For lab convenience default is open; change to your public IP/32 for better security."
  type        = string
  default     = "0.0.0.0/0"
}

variable "node_port" {
  description = "Fixed NodePort exposed from minikube and reached by ALB."
  type        = number
  default     = 30080
}

variable "app_replicas" {
  description = "Number of nginx replicas in Kubernetes."
  type        = number
  default     = 2
}

variable "root_volume_size" {
  description = "EC2 root volume size in GiB."
  type        = number
  default     = 20
}
