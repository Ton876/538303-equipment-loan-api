#!/usr/bin/env bash
# Hapus semua resource supaya kredit Learner Lab tidak terpakai.
set -uo pipefail

REGION="${AWS_REGION:-us-east-1}"
API_NAME="equipment-loan-api"

API_ID=$(aws apigatewayv2 get-apis --region "$REGION" \
  --query "Items[?Name=='$API_NAME'].ApiId | [0]" --output text)
if [ "$API_ID" != "None" ] && [ -n "$API_ID" ]; then
  aws apigatewayv2 delete-api --api-id "$API_ID" --region "$REGION"
  echo "API dihapus"
fi

aws lambda delete-function --function-name equipment-api --region "$REGION" && echo "Lambda dihapus"
aws dynamodb delete-table --table-name Equipment --region "$REGION" >/dev/null && echo "Tabel dihapus"
