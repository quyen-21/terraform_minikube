output "app_url" {
  description = "Open this URL in browser."
  value       = "http://${aws_lb.this.dns_name}"
}

output "alb_dns_name" {
  description = "ALB DNS name."
  value       = aws_lb.this.dns_name
}

output "instance_public_ip" {
  description = "EC2 public IP."
  value       = aws_instance.this.public_ip
}

output "ssh_command" {
  description = "SSH command for debugging."
  value       = "ssh -i ${local_sensitive_file.private_key.filename} ubuntu@${aws_instance.this.public_ip}"
}

output "private_key_path" {
  description = "Generated private key path."
  value       = local_sensitive_file.private_key.filename
  sensitive   = false
}

output "target_group_name" {
  description = "ALB target group name."
  value       = aws_lb_target_group.this.name
}
