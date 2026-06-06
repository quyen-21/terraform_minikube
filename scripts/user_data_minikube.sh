#!/bin/bash
set -euxo pipefail

exec > >(tee -a /var/log/minikube-bootstrap.log) 2>&1

# Setup swap space (4GB) to handle memory limits on micro instances
if [ ! -f /swapfile ]; then
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi

export DEBIAN_FRONTEND=noninteractive
NODE_PORT="${node_port}"
APP_REPLICAS="${app_replicas}"

apt-get update -y
apt-get install -y ca-certificates curl apt-transport-https docker.io conntrack socat jq

systemctl enable docker
systemctl start docker
usermod -aG docker ubuntu || true

# Install kubectl
K8S_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)
curl -fsSLO "https://dl.k8s.io/release/$K8S_VERSION/bin/linux/amd64/kubectl"
install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm -f kubectl

# Install minikube
curl -fsSLO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
install minikube-linux-amd64 /usr/local/bin/minikube
rm -f minikube-linux-amd64

# Choose safe memory based on instance size.
TOTAL_MEM_MB=$(free -m | awk '/^Mem:/{print $2}')

if [ "$TOTAL_MEM_MB" -lt 1200 ]; then
  # Use 900mb memory to bypass minikube's physical RAM check, backed by host swap space
  MINIKUBE_MEM=900
elif [ "$TOTAL_MEM_MB" -lt 3500 ]; then
  MINIKUBE_MEM=2200
else
  MINIKUBE_MEM=3000
fi

# Start minikube as ubuntu user.
# --ports exposes EC2 host port 30080 to the minikube node.
# --listen-address=0.0.0.0 lets ALB reach that port through the EC2 security group.
MINIKUBE_MEMORY="$MINIKUBE_MEM"mb
sudo -u ubuntu -H sg docker -c "minikube start --driver=docker --cpus=1 --memory=$MINIKUBE_MEMORY --listen-address=0.0.0.0 --ports=$NODE_PORT:$NODE_PORT --force --extra-config=kubeadm.ignore-preflight-errors=NumCPU"
# Deploy nginx inside Kubernetes with a custom 'hello Xbrain' page.
cat <<EOF > /tmp/web-app.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: web-html
data:
  index.html: |
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Hello Xbrain</title>
        <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;800&display=swap" rel="stylesheet">
        <style>
            body {
                margin: 0;
                padding: 0;
                display: flex;
                justify-content: center;
                align-items: center;
                min-height: 100vh;
                background: linear-gradient(135deg, #0f172a 0%, #1e1b4b 100%);
                font-family: 'Outfit', sans-serif;
                color: #ffffff;
                overflow: hidden;
            }
            .container {
                text-align: center;
                position: relative;
                z-index: 10;
                padding: 2.5rem;
                border-radius: 24px;
                background: rgba(255, 255, 255, 0.03);
                backdrop-filter: blur(16px);
                -webkit-backdrop-filter: blur(16px);
                border: 1px solid rgba(255, 255, 255, 0.08);
                box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.5);
                animation: fadeIn 1s ease-out;
            }
            h1 {
                font-size: 3.5rem;
                font-weight: 800;
                margin: 0 0 1rem 0;
                background: linear-gradient(to right, #38bdf8, #818cf8, #c084fc);
                -webkit-background-clip: text;
                -webkit-text-fill-color: transparent;
                letter-spacing: -0.05em;
            }
            p {
                font-size: 1.1rem;
                color: #94a3b8;
                font-weight: 300;
                margin: 0;
            }
            .badge {
                display: inline-block;
                padding: 0.25rem 0.75rem;
                border-radius: 9999px;
                background: rgba(99, 102, 241, 0.15);
                color: #a5b4fc;
                font-size: 0.85rem;
                font-weight: 600;
                margin-bottom: 1.5rem;
                border: 1px solid rgba(99, 102, 241, 0.3);
            }
            @keyframes fadeIn {
                from { opacity: 0; transform: translateY(20px); }
                to { opacity: 1; transform: translateY(0); }
            }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="badge">Kubernetes & AWS ALB Lab</div>
            <h1>hello Xbrain</h1>
            <p>Deployment is active & healthy</p>
        </div>
    </body>
    </html>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: $APP_REPLICAS
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - name: nginx
        image: nginx:1.27-alpine
        ports:
        - containerPort: 80
        volumeMounts:
        - name: html-volume
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html-volume
        configMap:
          name: web-html
EOF

sudo -u ubuntu -H kubectl apply -f /tmp/web-app.yaml

# Expose by fixed NodePort.
cat > /tmp/web-service.yaml <<YAML
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - name: http
      protocol: TCP
      port: 80
      targetPort: 80
      nodePort: $NODE_PORT
YAML

sudo -u ubuntu -H kubectl apply -f /tmp/web-service.yaml

# Wait until app is ready.
sudo -u ubuntu -H kubectl rollout status deployment/web --timeout=180s
sudo -u ubuntu -H kubectl wait --for=condition=ready pod -l app=web --timeout=180s

# Verify NodePort from EC2 host.
for i in $(seq 1 60); do
  if curl -fsSI "http://127.0.0.1:$NODE_PORT" >/dev/null; then
    break
  fi
  sleep 5
  if [ "$i" -eq 60 ]; then
    echo "NodePort $NODE_PORT did not respond in time"
    exit 1
  fi
done

sudo -u ubuntu -H kubectl get nodes -o wide
sudo -u ubuntu -H kubectl get deploy,rs,pods,svc -o wide

touch /var/log/minikube-ready
