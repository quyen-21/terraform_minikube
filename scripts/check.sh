#!/usr/bin/env bash
set -euo pipefail

KEY_PATH="$(terraform output -raw private_key_path)"
EC2_IP="$(terraform output -raw instance_public_ip)"
APP_URL="$(terraform output -raw app_url)"
TG_NAME="$(terraform output -raw target_group_name)"
REGION="$(terraform output -json 2>/dev/null >/dev/null; terraform console <<< 'var.aws_region' | tr -d '"')"

chmod 600 "$KEY_PATH" 2>/dev/null || true

echo "========== Local HTTP check =========="
curl -I "$APP_URL" || true

echo
echo "========== EC2 / minikube check =========="
ssh -o StrictHostKeyChecking=no -i "$KEY_PATH" ubuntu@"$EC2_IP" '
  set -e
  echo "--- minikube status ---"
  minikube status || true
  echo "--- k8s resources ---"
  kubectl get nodes -o wide || true
  kubectl get deploy,rs,pods,svc -o wide || true
  echo "--- local NodePort ---"
  curl -I http://127.0.0.1:30080 || true
  echo "--- bootstrap log tail ---"
  sudo tail -n 80 /var/log/minikube-bootstrap.log || true
'

echo
echo "========== ALB Target Health =========="
TG_ARN="$(aws elbv2 describe-target-groups --names "$TG_NAME" --region "$REGION" --query 'TargetGroups[0].TargetGroupArn' --output text 2>/dev/null || true)"
if [ -n "$TG_ARN" ] && [ "$TG_ARN" != "None" ]; then
  aws elbv2 describe-target-health --target-group-arn "$TG_ARN" --region "$REGION" --output table || true
else
  echo "Could not find target group ARN. Make sure AWS CLI is configured."
fi
