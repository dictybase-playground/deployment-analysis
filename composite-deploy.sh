#!/bin/bash
set -euo pipefail

# Composite Deploy Script
# Translated from .github/workflows/composite-deploy.yaml
#
# This script deploys applications using dagger and just.
# It requires several environment variables to be set before running.

# =============================================================================
# Configuration - Set these variables before running the script
# =============================================================================

# Required inputs
: "${APP:?APP must be set (e.g., 'dicty-frontpage')}"
: "${REPOSITORY:?REPOSITORY must be set (e.g., 'dictybase/frontendx')}"
: "${REF:?REF must be set (branch, tag, or SHA to checkout)}"
: "${DOCKERFILE:?DOCKERFILE must be set (location of the Dockerfile)}"
: "${DOCKER_IMAGE:?DOCKER_IMAGE must be set (Docker image name)}"
: "${CLUSTER:?CLUSTER must be set (name of kubernetes cluster)}"
: "${CLUSTER_STATE_STORAGE:?CLUSTER_STATE_STORAGE must be set (location of cluster state)}"
: "${PROJECT:?PROJECT must be set (Project name)}"
: "${STACK:?STACK must be set (Pulumi stack name)}"

# Optional inputs with defaults
DOCKER_NAMESPACE="${DOCKER_NAMESPACE:-dictybase}"
APPLICATION_TYPE="${APPLICATION_TYPE:-microservice}"
ENVIRONMENT="${ENVIRONMENT:-development}"

# Required secrets (must be set as environment variables)
: "${DEPLOY_SA_KEY:?DEPLOY_SA_KEY must be set (GCP service account key JSON)}"
: "${PULUMI_STATE_STORAGE:?PULUMI_STATE_STORAGE must be set}"
: "${GH_DEPLOY_TOKEN:?GH_DEPLOY_TOKEN must be set (GitHub deploy token)}"
: "${DOCKERHUB_USER:?DOCKERHUB_USER must be set}"
: "${DOCKER_PASS:?DOCKER_PASS must be set}"

# =============================================================================
# Setup
# =============================================================================

WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT

echo "Working directory: $WORK_DIR"
cd "$WORK_DIR"

# =============================================================================
# Step 1: Checkout dagger repo with justfile
# =============================================================================

echo "Checking out dagger repository..."
git clone --branch develop --depth 1 \
  https://github.com/dictybase-docker/dagger-of-dcr.git .

# =============================================================================
# Step 2: Setup just binary
# =============================================================================

echo "Setting up just binary..."

JUST_VERSION="1.28.0"
JUST_ARCH="x86_64-unknown-linux-musl"  # Adjust for your platform if needed

if ! command -v just &> /dev/null; then
  echo "Installing just ${JUST_VERSION}..."
  curl -sSL "https://github.com/casey/just/releases/download/${JUST_VERSION}/just-${JUST_VERSION}-${JUST_ARCH}.tar.gz" \
    | tar -xz -C /tmp
  sudo mv /tmp/just /usr/local/bin/just
  sudo chmod +x /usr/local/bin/just
else
  echo "just is already installed: $(just --version)"
fi

# =============================================================================
# Step 3: Create the env file for deployment
# =============================================================================

echo "Creating .env file..."
cat > .env <<EOF
DOCKERFILE=${DOCKERFILE}
DOCKER_NAMESPACE=${DOCKER_NAMESPACE}
DOCKER_IMAGE=${DOCKER_IMAGE}
REPOSITORY=${REPOSITORY}
ENVIRONMENT=${ENVIRONMENT}
PROJECT=${PROJECT}
STACK=${STACK}
APP=${APP}
EOF

echo ".env file created with the following contents:"
cat .env

# =============================================================================
# Step 4: GCP Authentication
# =============================================================================

echo "Setting up GCP authentication..."

# Create a temporary file for the service account key
GCP_CREDS_FILE=$(mktemp)
echo "$DEPLOY_SA_KEY" > "$GCP_CREDS_FILE"

# Set the GOOGLE_APPLICATION_CREDENTIALS environment variable
export GOOGLE_APPLICATION_CREDENTIALS="$GCP_CREDS_FILE"

echo "GCP credentials file: $GCP_CREDS_FILE"

# =============================================================================
# Step 5: Deploy
# =============================================================================

echo "Deploying ${APPLICATION_TYPE}..."

if [[ "$APPLICATION_TYPE" == "backend" ]] || [[ "$APPLICATION_TYPE" == "microservice" ]]; then
  echo "Running backend deployment..."
  just deploy-backend \
    "$CLUSTER" \
    "$CLUSTER_STATE_STORAGE" \
    "$PULUMI_STATE_STORAGE" \
    "$GCP_CREDS_FILE" \
    "$REF" \
    "$GH_DEPLOY_TOKEN" \
    "$DOCKERHUB_USER" \
    "$DOCKER_PASS"
elif [[ "$APPLICATION_TYPE" == "frontend" ]]; then
  echo "Running frontend deployment..."
  just deploy-frontend \
    "$CLUSTER" \
    "$CLUSTER_STATE_STORAGE" \
    "$PULUMI_STATE_STORAGE" \
    "$GCP_CREDS_FILE" \
    "$REF" \
    "$GH_DEPLOY_TOKEN" \
    "$DOCKERHUB_USER" \
    "$DOCKER_PASS"
else
  echo "Error: Unknown application type '$APPLICATION_TYPE'"
  echo "Must be one of: backend, microservice, frontend"
  exit 1
fi

echo "Deployment completed successfully!"
