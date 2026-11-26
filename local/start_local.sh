#!/usr/bin/env bash
# Jalankan API secara lokal: AWS SAM CLI (API Gateway + Lambda) + DynamoDB Local.
# Dipakai karena akun Learner Lab tidak mengizinkan Lambda, API Gateway HTTP API, dan DynamoDB CreateTable.
set -euo pipefail
cd "$(dirname "$0")/.."

docker network inspect sam-net >/dev/null 2>&1 || docker network create sam-net
if ! docker ps --format '{{.Names}}' | grep -q '^dynamodb-local$'; then
  docker rm -f dynamodb-local >/dev/null 2>&1 || true
  docker run -d --name dynamodb-local --network sam-net -p 8000:8000 amazon/dynamodb-local
  sleep 3
fi

# DynamoDB Local menerima kredensial apa saja
export AWS_ACCESS_KEY_ID=local AWS_SECRET_ACCESS_KEY=local AWS_SESSION_TOKEN=local AWS_DEFAULT_REGION=us-east-1

aws dynamodb describe-table --table-name Equipment --endpoint-url http://localhost:8000 >/dev/null 2>&1 || \
  aws dynamodb create-table --table-name Equipment \
    --attribute-definitions AttributeName=id,AttributeType=S \
    --key-schema AttributeName=id,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --endpoint-url http://localhost:8000 >/dev/null
aws dynamodb list-tables --endpoint-url http://localhost:8000 --output text

sam validate --lint
sam local start-api --env-vars local/env.json --docker-network sam-net --port 3000
