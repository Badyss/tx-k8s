#!/usr/bin/env bash
set -euo pipefail
source "${1:-./config.env}"

if [[ "$BUILD_LOCAL" == "true" ]]; then
  HASH=$(git -C "$APP_DIR" rev-parse --short HEAD 2>/dev/null || echo "dev")
  TAG="${HASH}-$(date +%s)"
  TARGET_IMAGE="${APP_NAME}:${TAG}"
  echo "Build et import de l'image locale : ${TARGET_IMAGE}..."
  docker build -t "$TARGET_IMAGE" "$APP_DIR"
  k3d image import "$TARGET_IMAGE" -c "$CLUSTER_NAME"
  PULL_POLICY="IfNotPresent"
else
  TARGET_IMAGE="$APP_IMAGE"
  PULL_POLICY="Always"
fi

kubectl apply --validate=false -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${APP_NAME}
spec:
  replicas: ${APP_REPLICAS}
  selector:
    matchLabels:
      app: ${APP_NAME}
  template:
    metadata:
      labels:
        app: ${APP_NAME}
    spec:
      containers:
        - name: app
          image: ${TARGET_IMAGE}
          imagePullPolicy: ${PULL_POLICY}
          ports:
            - containerPort: ${APP_PORT}
          env:
            - name: DB_HOST
              value: "${DB_NAME}"
            - name: DB_PORT
              value: "${DB_PORT}"
            - name: DB_USER
              valueFrom: { secretKeyRef: { name: db-credentials, key: DB_USER } }
            - name: DB_PASSWORD
              valueFrom: { secretKeyRef: { name: db-credentials, key: DB_PASSWORD } }
            - name: DB_NAME
              valueFrom: { secretKeyRef: { name: db-credentials, key: DB_DATABASE } }
          resources:
            limits: { cpu: "${APP_CPU_LIMIT}", memory: "${APP_MEM_LIMIT}" }
---
apiVersion: v1
kind: Service
metadata:
  name: ${APP_NAME}
spec:
  type: NodePort
  selector: { app: ${APP_NAME} }
  ports: [{ port: ${APP_PORT}, targetPort: ${APP_PORT}, nodePort: 30080 }]
EOF

kubectl rollout status deployment/"${APP_NAME}"
echo "App à jour sur http://localhost:${HOST_PORT}"
