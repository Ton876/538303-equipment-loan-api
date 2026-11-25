#!/usr/bin/env bash
# Tes keempat endpoint CRUD. Pakai: API_URL=https://xxxx.execute-api.us-east-1.amazonaws.com bash test/smoke_test.sh
set -euo pipefail

: "${API_URL:?isi API_URL dulu}"

show() { echo; echo "== $1"; }

show "1. CREATE  POST /equipment"
CREATED=$(curl -s -w '\nHTTP %{http_code}\n' -X POST "$API_URL/equipment" \
  -H 'Content-Type: application/json' \
  -d '{"name":"Router TP-Link","category":"network"}')
echo "$CREATED"
ID=$(echo "$CREATED" | head -n1 | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')

show "2. READ    GET /equipment/$ID"
curl -s -w '\nHTTP %{http_code}\n' "$API_URL/equipment/$ID"

show "3. UPDATE  PUT /equipment/$ID"
curl -s -w '\nHTTP %{http_code}\n' -X PUT "$API_URL/equipment/$ID" \
  -H 'Content-Type: application/json' \
  -d '{"status":"borrowed","borrower":"Aston"}'

show "4. DELETE  DELETE /equipment/$ID"
curl -s -w '\nHTTP %{http_code}\n' -X DELETE "$API_URL/equipment/$ID"

show "5. READ lagi (harus 404 karena sudah dihapus)"
curl -s -w '\nHTTP %{http_code}\n' "$API_URL/equipment/$ID"

show "6. CREATE tanpa name (harus 400)"
curl -s -w '\nHTTP %{http_code}\n' -X POST "$API_URL/equipment" \
  -H 'Content-Type: application/json' -d '{"category":"network"}'
