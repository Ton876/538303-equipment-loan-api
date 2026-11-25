#!/usr/bin/env bash
# Bikin semua resource Track C di AWS Learner Lab (jalankan di CloudShell).
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
TABLE="Equipment"
FUNCTION="equipment-api"
API_NAME="equipment-loan-api"

cd "$(dirname "$0")/.."

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ROLE_ARN=$(aws iam get-role --role-name LabRole --query Role.Arn --output text)
echo "Account: $ACCOUNT_ID"
echo "Role:    $ROLE_ARN"

echo "[1/5] DynamoDB table"
if aws dynamodb describe-table --table-name "$TABLE" --region "$REGION" >/dev/null 2>&1; then
  echo "table sudah ada, dilewati"
else
  aws dynamodb create-table \
    --table-name "$TABLE" \
    --attribute-definitions AttributeName=id,AttributeType=S \
    --key-schema AttributeName=id,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region "$REGION" >/dev/null
  aws dynamodb wait table-exists --table-name "$TABLE" --region "$REGION"
fi

echo "[2/5] Lambda function"
(cd lambda && zip -q -j ../function.zip app.py)
if aws lambda get-function --function-name "$FUNCTION" --region "$REGION" >/dev/null 2>&1; then
  aws lambda update-function-code --function-name "$FUNCTION" \
    --zip-file fileb://function.zip --region "$REGION" >/dev/null
else
  aws lambda create-function \
    --function-name "$FUNCTION" \
    --runtime python3.12 \
    --handler app.handler \
    --role "$ROLE_ARN" \
    --zip-file fileb://function.zip \
    --environment "Variables={TABLE_NAME=$TABLE}" \
    --timeout 10 \
    --region "$REGION" >/dev/null
fi
aws lambda wait function-active-v2 --function-name "$FUNCTION" --region "$REGION"
FUNCTION_ARN=$(aws lambda get-function --function-name "$FUNCTION" \
  --query Configuration.FunctionArn --output text --region "$REGION")

echo "[3/5] HTTP API"
API_ID=$(aws apigatewayv2 get-apis --region "$REGION" \
  --query "Items[?Name=='$API_NAME'].ApiId | [0]" --output text)
if [ "$API_ID" = "None" ] || [ -z "$API_ID" ]; then
  API_ID=$(aws apigatewayv2 create-api --name "$API_NAME" --protocol-type HTTP \
    --region "$REGION" --query ApiId --output text)

  echo "[4/5] Integration dan routes"
  INTEGRATION_ID=$(aws apigatewayv2 create-integration --api-id "$API_ID" \
    --integration-type AWS_PROXY --integration-uri "$FUNCTION_ARN" \
    --payload-format-version 2.0 --region "$REGION" \
    --query IntegrationId --output text)
  for ROUTE in "POST /equipment" "GET /equipment/{id}" "PUT /equipment/{id}" "DELETE /equipment/{id}"; do
    aws apigatewayv2 create-route --api-id "$API_ID" --route-key "$ROUTE" \
      --target "integrations/$INTEGRATION_ID" --region "$REGION" >/dev/null
  done
  aws apigatewayv2 create-stage --api-id "$API_ID" --stage-name '$default' \
    --auto-deploy --region "$REGION" >/dev/null

  echo "[5/5] Izin API Gateway memanggil Lambda"
  aws lambda add-permission --function-name "$FUNCTION" \
    --statement-id apigw-invoke --action lambda:InvokeFunction \
    --principal apigateway.amazonaws.com \
    --source-arn "arn:aws:execute-api:$REGION:$ACCOUNT_ID:$API_ID/*/*" \
    --region "$REGION" >/dev/null
else
  echo "API sudah ada, routes dilewati"
fi

API_URL="https://$API_ID.execute-api.$REGION.amazonaws.com"
echo
echo "Selesai. API URL:"
echo "$API_URL"
echo "Tes: API_URL=$API_URL bash test/smoke_test.sh"
