#!/usr/bin/env bash
set -euo pipefail

mkdir -p generated
terraform init
terraform apply -auto-approve

KEY_PATH="$(terraform output -raw private_key_path)"
chmod 600 "$KEY_PATH" 2>/dev/null || true

echo
echo "========== DONE =========="
echo "App URL: $(terraform output -raw app_url)"
echo "SSH:     $(terraform output -raw ssh_command)"
echo
echo "If the browser does not open immediately, check target health or run: bash scripts/check.sh"
