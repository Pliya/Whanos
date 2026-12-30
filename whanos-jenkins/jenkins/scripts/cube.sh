#!/usr/bin/env bash
##
## EPITECH PROJECT, 2025
## script
## File description:
## script
##

set -euo pipefail

PROJECT_DIR=${WORKSPACE:-/workspace}
REGISTRY=${REGISTRY:-whanosacr123.azurecr.io}
KUBECONFIG_PATH=${KUBECONFIG_PATH:-/var/lib/jenkins/.kube/config}
ACR_USER=${ACR_USER:-}
ACR_PASS=${ACR_PASS:-}
AZURE_SUBSCRIPTION_ID=${AZURE_SUBSCRIPTION_ID:-}
AZURE_TENANT_ID=${AZURE_TENANT_ID:-}
AZURE_CLIENT_ID=${AZURE_CLIENT_ID:-}
AZURE_CLIENT_SECRET=${AZURE_CLIENT_SECRET:-}
AKS_RESOURCE_GROUP=${AKS_RESOURCE_GROUP:-whanos-rg}
AKS_CLUSTER_NAME=${AKS_CLUSTER_NAME:-whanos-aks}

LANG_COUNT=0
LANG=""

cd "$PROJECT_DIR"

if [ -f "Makefile" ]; then
    LANG="c"
    LANG_COUNT=$((LANG_COUNT+1))
elif [ -f "app/pom.xml" ]; then
    LANG="java"
    LANG_COUNT=$((LANG_COUNT+1))
elif [ -f "package.json" ]; then
    LANG="javasprit"
    LANG_COUNT=$((LANG_COUNT+1))
elif [ -f "requirements.txt" ]; then
    LANG="python"
    LANG_COUNT=$((LANG_COUNT+1))
elif [ -f "app/main.bf" ] || [ -f "main.bf" ]; then
    LANG="befunge"
    LANG_COUNT=$((LANG_COUNT+1))
elif [ -f "app/main.go" ]; then
    LANG="go"
    LANG_COUNT=$((LANG_COUNT+1))
elif [ -f "Makefile" ]; then
    LANG="c++"
    LANG_COUNT=$((LANG_COUNT+1))
else
    echo "no embraced langage"
    exit 1
fi

if [ "$LANG_COUNT" -ne 1 ]; then
    echo " Incompatible repository."
    exit 1
fi

IMAGE_NAME="${REGISTRY}/whanos-${LANG}:${BUILD_NUMBER:-latest}"

if [ -f "Dockerfile" ]; then
    docker build -t "${IMAGE_NAME}" -f Dockerfile .
else
    docker build -t "${IMAGE_NAME}" -f "/var/jenkins_home/images/${LANG}/Dockerfile.standalone" .
fi

echo "Authenticating to Azure..."
az login --service-principal \
  -u "${AZURE_CLIENT_ID}" \
  -p "${AZURE_CLIENT_SECRET}" \
  --tenant "${AZURE_TENANT_ID}" 2>&1

AZ_LOGIN_STATUS=$?
if [ $AZ_LOGIN_STATUS -ne 0 ]; then
    echo "Erreur lors de l'authentification Azure (code: $AZ_LOGIN_STATUS)"
    exit 1
fi

echo "✅ Authentification Azure réussie"

az account set --subscription "${AZURE_SUBSCRIPTION_ID}" 2>&1
if [ $? -ne 0 ]; then
    echo "Erreur lors du changement de subscription"
    exit 1
fi

# Connexion à ACR
echo "Logging in to ACR..."
echo "Registry: ${REGISTRY}"
ACR_NAME="${REGISTRY%%.*}"
echo "ACR Name: ${ACR_NAME}"

if [ -n "${ACR_USER}" ] && [ -n "${ACR_PASS}" ]; then
    echo "${ACR_PASS}" | docker login "${REGISTRY}" -u "${ACR_USER}" --password-stdin 2>&1
    DOCKER_LOGIN_STATUS=$?
    if [ $DOCKER_LOGIN_STATUS -eq 0 ]; then
        echo "Docker login successful with credentials"
    else
        echo "docker login failed (code: $DOCKER_LOGIN_STATUS), trying az acr login..."
    fi
else
    echo "ACR credentials not provided in environment"
    DOCKER_LOGIN_STATUS=1
fi


docker push "${IMAGE_NAME}"

az aks get-credentials --resource-group "${AKS_RESOURCE_GROUP}" --name "${AKS_CLUSTER_NAME}" --overwrite-existing


if [ -f "whanos.yml" ]; then
    RAW_NAME=$(basename "$PROJECT_DIR")
    DEPLOYMENT_NAME=$(echo "$RAW_NAME" | tr '_' '-' | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]//g' | sed 's/^[^a-z0-9]*//;s/[^a-z0-9]*$//')
    
    if [ -z "$DEPLOYMENT_NAME" ]; then
        DEPLOYMENT_NAME="whanos-app"
    fi
    
    REPLICAS=$(yq eval '.deployment.replicas // 1' whanos.yml)
    PORTS=$(yq eval '.deployment.ports | join(",")' whanos.yml 2>/dev/null || echo "")

    cat <<EOF > k8s-deploy.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${DEPLOYMENT_NAME}
spec:
  replicas: ${REPLICAS}
  selector:
    matchLabels:
      app: ${DEPLOYMENT_NAME}
  template:
    metadata:
      labels:
        app: ${DEPLOYMENT_NAME}
    spec:
      containers:
        - name: ${DEPLOYMENT_NAME}
          image: ${IMAGE_NAME}
          ports:
$(for port in $(echo "$PORTS" | tr ',' ' '); do echo "            - containerPort: $port"; done)
EOF

    kubectl apply -f k8s-deploy.yaml

    if [ -n "$PORTS" ]; then
        echo "Exposing service on AKS..."
        kubectl expose deployment "${DEPLOYMENT_NAME}" \
          --type=LoadBalancer --port=${PORTS%%,*} --target-port=${PORTS%%,*} || true
    fi
else
    echo "No whanos.yml found, Skipping deployment"
fi
echo "Build Complete"