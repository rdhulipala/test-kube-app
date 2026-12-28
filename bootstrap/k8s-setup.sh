#!/bin/bash
# EC2 "user data" script: installs k3s (lightweight Kubernetes) and deploys a
# small web app on port 80. Runs once, as root, on first boot.
# Intended for: Ubuntu 24.04 LTS on x86_64 (t3.*) or arm64 (t4g.*).
# Log on the server: /var/log/cloud-init-output.log
set -euo pipefail

# Swap gives small instances some breathing room.
if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# Install k3s. Traefik (the bundled ingress) is off to save memory and
# leave port 80 free for the app.
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server --disable traefik" sh -

# Wait for the node to register, then to become ready.
until k3s kubectl get nodes --no-headers 2>/dev/null | grep -q .; do sleep 3; done
k3s kubectl wait --for=condition=Ready node --all --timeout=300s

# The app. Edit /home/ubuntu/app.yaml later and re-apply to change it.
cat > /home/ubuntu/app.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: hello-html
data:
  index.html: |
    <!DOCTYPE html>
    <html>
      <head><title>Hello Kubernetes</title></head>
      <body style="font-family: sans-serif; text-align: center; margin-top: 15vh">
        <h1>Hello from Kubernetes on AWS</h1>
      </body>
    </html>
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hello
spec:
  replicas: 2
  selector:
    matchLabels:
      app: hello
  template:
    metadata:
      labels:
        app: hello
    spec:
      containers:
        - name: web
          image: nginx:stable-alpine
          ports:
            - containerPort: 80
          resources:
            requests:
              cpu: 25m
              memory: 16Mi
            limits:
              memory: 64Mi
          readinessProbe:
            httpGet:
              path: /
              port: 80
          volumeMounts:
            - name: html
              mountPath: /usr/share/nginx/html
      volumes:
        - name: html
          configMap:
            name: hello-html
---
# k3s's built-in load balancer publishes this on the server's own port 80.
# It does not create a paid AWS load balancer.
apiVersion: v1
kind: Service
metadata:
  name: hello
spec:
  type: LoadBalancer
  selector:
    app: hello
  ports:
    - port: 80
      targetPort: 80
EOF
chown ubuntu:ubuntu /home/ubuntu/app.yaml

k3s kubectl apply -f /home/ubuntu/app.yaml
k3s kubectl rollout status deployment/hello --timeout=300s
echo "App deployed."
