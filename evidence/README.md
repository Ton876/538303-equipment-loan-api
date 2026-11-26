# Bukti AWS (Week 12)

Semua diambil dari terminal AWS Cloud9 (EC2, us-east-1) di akun AWS Academy, 26 November 2026.

| File | Isi |
|---|---|
| 01-akses-aws-ditolak.jpg | Cek akses Track C. LabRole tidak ada, CreateRole ditolak, API Gateway HTTP API ditolak, DynamoDB CreateTable ditolak (AccessDenied). |
| 02-sam-docker-di-cloud9.png | AWS SAM CLI 1.148.0 dan Docker tersedia di Cloud9, identitas voclabs. |
| 03-sam-local-start-api.jpg | DynamoDB Local + tabel Equipment, template SAM valid, 4 route terpasang di `sam local start-api` (port 3000). |
| 04-smoke-test-crud.jpg | Hasil `test/smoke_test.sh`: POST 201, GET 200, PUT 200, DELETE 200, GET setelah hapus 404, POST tanpa name 400. |
| 05-data-di-dynamodb-local.jpg | Container dynamodb-local berjalan, data yang dibuat lewat API tersimpan di tabel Equipment. |
