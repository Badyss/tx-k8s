#!/usr/bin/env bash
set -euo pipefail
source "${1:-./config.env}"

command -v docker &>/dev/null || { echo "Docker requis."; exit 1; }
command -v k3d &>/dev/null || curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
command -v kubectl &>/dev/null || {
  curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
  chmod +x kubectl && sudo mv kubectl /usr/local/bin/
}

if ! k3d cluster list | grep -q "^${CLUSTER_NAME} "; then
  k3d cluster create "$CLUSTER_NAME" --agents 1 -p "${HOST_PORT}:30080@server:0" --wait
fi

kubectl apply --validate=false -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: db-credentials
type: Opaque
stringData:
  DB_USER: "${DB_USER}"
  DB_PASSWORD: "${DB_PASSWORD}"
  DB_DATABASE: "${DB_DATABASE}"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${DB_NAME}
spec:
  replicas: 1
  selector:
    matchLabels:
      app: ${DB_NAME}
  template:
    metadata:
      labels:
        app: ${DB_NAME}
    spec:
      containers:
        - name: db
          image: ${DB_IMAGE}
          ports:
            - containerPort: ${DB_PORT}
          env:
            - name: PGPORT
              value: "${DB_PORT}"
            - name: POSTGRES_USER
              valueFrom: { secretKeyRef: { name: db-credentials, key: DB_USER } }
            - name: POSTGRES_PASSWORD
              valueFrom: { secretKeyRef: { name: db-credentials, key: DB_PASSWORD } }
            - name: POSTGRES_DB
              valueFrom: { secretKeyRef: { name: db-credentials, key: DB_DATABASE } }
          resources:
            limits: { cpu: "${DB_CPU_LIMIT}", memory: "${DB_MEM_LIMIT}" }
---
apiVersion: v1
kind: Service
metadata:
  name: ${DB_NAME}
spec:
  selector: { app: ${DB_NAME} }
  ports: [{ port: ${DB_PORT}, targetPort: ${DB_PORT} }]
EOF

# Déploie l'application dans la foulée
./update.sh "${1:-./config.env}"
