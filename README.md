# Terraform Minikube ALB Simple Lab

Project này triển khai đúng hướng đơn giản:

```text
Browser
  -> AWS ALB :80
  -> EC2 :30080
  -> minikube NodePort :30080
  -> Kubernetes Service web
  -> nginx Pods
```

## Đáp ứng yêu cầu lab

- Dựng EC2 và hạ tầng AWS bằng Terraform.
- Chạy minikube trên EC2.
- App nginx chạy trong Kubernetes, không cài thẳng trên EC2.
- App truy cập được từ Internet qua ALB.
- Một lệnh dựng toàn bộ.
- Có nhiều Terraform providers: `aws`, `random`, `tls`, `local`, `null`.

## Cần chuẩn bị

Trên máy local cần có:

- Terraform
- AWS CLI đã cấu hình credential
- Git Bash hoặc terminal tương đương

Kiểm tra nhanh:

```bash
terraform -version
aws sts get-caller-identity
```

## Chạy nhanh

```bash
bash scripts/up.sh
```

Hoặc chạy thủ công:

```bash
terraform init
terraform apply -auto-approve
terraform output app_url
```

Sau khi chạy xong, mở URL từ output `app_url`.

## Kiểm tra nếu gặp 502 Bad Gateway

Chạy:

```bash
bash scripts/check.sh
```

Hoặc SSH vào EC2:

```bash
terraform output ssh_command
```

Sau đó kiểm tra trên EC2:

```bash
minikube status
kubectl get nodes
kubectl get deploy,rs,pods,svc
curl -I http://127.0.0.1:30080
sudo tail -n 100 /var/log/minikube-bootstrap.log
```

Nếu `curl -I http://127.0.0.1:30080` trên EC2 trả `HTTP/1.1 200 OK` nhưng ALB vẫn 502, hãy kiểm tra Target Group health và Security Group.

## Dọn tài nguyên để tránh tốn tiền

```bash
bash scripts/destroy.sh
```

Hoặc:

```bash
terraform destroy -auto-approve
```

## Ghi chú quan trọng

- Mặc định `instance_type = "t3.medium"` để minikube chạy ổn hơn.
- Mặc định SSH mở `0.0.0.0/0` cho dễ lab. Nên đổi `allowed_ssh_cidr` thành IP của bạn, ví dụ `1.2.3.4/32`.
- Không dùng Kubernetes provider qua SSH tunnel, vì cách đó dễ lỗi tunnel và sinh 502 khi app chưa deploy thành công.
