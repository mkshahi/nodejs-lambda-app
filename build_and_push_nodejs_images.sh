#!/bin/bash

set -e

REGION="us-east-1"
REPO_NAME="custom-nodejs-build"
DOCKER_LATEST_PATH="/root/code/docker/Dockerfile.latest"
DOCKER_ENHANCED_PATH="/root/code/docker/Dockerfile.enhanced"
DOCKER_CONTEXT="/root/code/docker"

echo "📦 Creating ECR repository: $REPO_NAME"
aws ecr create-repository --repository-name "$REPO_NAME" --region "$REGION" > /dev/null

echo "🔗 Fetching repository URI"
ECR_REPO=$(aws ecr describe-repositories \
  --repository-names "$REPO_NAME" \
  --region "$REGION" \
  --query 'repositories[0].repositoryUri' \
  --output text)

echo "🔐 Logging in to ECR"
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$(echo $ECR_REPO | cut -d'/' -f1)"

build_and_push() {
  TAG=$1
  DOCKERFILE=$2

  echo "🚧 Building image: $TAG"
  docker build -f "$DOCKERFILE" -t "$REPO_NAME:$TAG" "$DOCKER_CONTEXT" > /dev/null

  echo "🏷️ Tagging image: $ECR_REPO:$TAG"
  docker tag "$REPO_NAME:$TAG" "$ECR_REPO:$TAG"

  echo "📤 Pushing image: $ECR_REPO:$TAG"
  docker push "$ECR_REPO:$TAG"
}

build_and_push "latest" "$DOCKER_LATEST_PATH"
build_and_push "enhanced" "$DOCKER_ENHANCED_PATH"

echo "✅ All images built and pushed successfully!"