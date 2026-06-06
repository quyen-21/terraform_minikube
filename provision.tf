resource "null_resource" "wait_for_app" {
  triggers = {
    instance_id      = aws_instance.this.id
    user_data_sha256 = sha256(aws_instance.this.user_data)
  }

  connection {
    type        = "ssh"
    user        = "ubuntu"
    host        = aws_instance.this.public_ip
    private_key = tls_private_key.ssh.private_key_pem
    timeout     = "10m"
  }

  provisioner "remote-exec" {
    inline = [
      "echo '[1/4] Waiting for cloud-init to finish...'",
      "sudo cloud-init status --wait || (echo 'cloud-init failed'; sudo tail -n 200 /var/log/cloud-init-output.log; exit 1)",
      "echo '[2/4] Checking bootstrap marker...'",
      "test -f /var/log/minikube-ready || (sudo tail -n 200 /var/log/minikube-bootstrap.log; exit 1)",
      "echo '[3/4] Checking Kubernetes resources...'",
      "kubectl get nodes",
      "kubectl get deploy,rs,pods,svc",
      "echo '[4/4] Checking local NodePort...'",
      "curl -fsSI http://127.0.0.1:${var.node_port}"
    ]
  }

  depends_on = [aws_lb_target_group_attachment.this]
}
