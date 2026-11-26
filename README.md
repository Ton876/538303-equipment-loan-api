# Equipment Loan API (Cloud Computing, Week 12)

Proyek individu mata kuliah Cloud Computing. Ini API sederhana untuk mencatat peminjaman alat lab, dibuat di AWS Learner Lab dengan **Track C (Serverless)**.

## Use case

Lab kampus punya banyak alat (kabel, router, laptop, dll). Petugas perlu mencatat alat apa saja yang ada, siapa yang sedang meminjam, dan statusnya. API ini menyimpan data alat tersebut dan menyediakan operasi CRUD.

## Arsitektur

```
Client (curl / Postman)
        |
        v  HTTPS
API Gateway (HTTP API)
        |
        v  invoke
Lambda (Python 3.12, role: LabRole)
        |
        v  boto3
DynamoDB (tabel: Equipment)
```

Log Lambda masuk ke CloudWatch Logs. Diagram lengkap ada di `docs/architecture.png` (rancangan) dan `docs/test-environment.png` (lingkungan uji Week 12).

## Data entity: Equipment

| Field | Tipe | Keterangan |
|---|---|---|
| `id` | string (partition key) | dibuat otomatis (UUID) |
| `name` | string | nama alat, wajib |
| `category` | string | misal `network`, `computer` |
| `status` | string | `available` atau `borrowed` |
| `borrower` | string | nama peminjam, kosong kalau tersedia |
| `updatedAt` | string | waktu update terakhir (ISO 8601, UTC) |

## Endpoint CRUD

| Operasi | Method + path | Respon sukses |
|---|---|---|
| Create | `POST /equipment` | 201 |
| Read | `GET /equipment/{id}` | 200 |
| Update | `PUT /equipment/{id}` | 200 |
| Delete | `DELETE /equipment/{id}` | 200 |

Error: 400 kalau input salah, 404 kalau `id` tidak ada.

## Struktur repo

```
lambda/app.py          kode Lambda (semua endpoint)
template.yaml          template AWS SAM (API Gateway HTTP API + Lambda + DynamoDB)
local/start_local.sh   jalankan API lokal: SAM CLI + DynamoDB Local
local/env.json         environment variable untuk mode lokal
deploy/deploy.sh       bikin semua resource AWS lewat AWS CLI
deploy/teardown.sh     hapus semua resource (biar kredit tidak kepakai)
test/smoke_test.sh     tes keempat endpoint pakai curl
docs/                  diagram arsitektur dan design brief
evidence/              screenshot dan output tes dari AWS
```

## Kendala di AWS Academy

Saat dicoba (26 Nov 2026), akun lab tidak mengizinkan resource inti Track C:

- role `LabRole` tidak ada, dan `iam:CreateRole` ditolak, jadi Lambda tidak punya execution role
- API Gateway HTTP API (`apigatewayv2`) ditolak
- `dynamodb:CreateTable` ditolak (AccessDenied)
- CloudShell tidak bisa dibuka

Buktinya ada di `evidence/01-akses-aws-ditolak.jpg`. Karena itu, untuk Week 12 API dijalankan dengan **AWS SAM CLI + DynamoDB Local** di AWS Cloud9 (EC2 di akun yang sama). Cara ini sudah dinyatakan boleh oleh dosen untuk kendala yang sama. Kode Lambda dan template SAM-nya sama persis dengan yang akan dipakai di AWS asli.

## Cara menjalankan

### A. Lokal (dipakai untuk Week 12)

Butuh Docker dan AWS SAM CLI (sudah ada di Cloud9).

```bash
bash local/start_local.sh          # DynamoDB Local + sam local start-api di port 3000
API_URL=http://127.0.0.1:3000 bash test/smoke_test.sh
```

### B. AWS asli (kalau akses sudah tersedia)

```bash
sam deploy --guided                # pakai template.yaml
# atau, dengan AWS CLI saja:
bash deploy/deploy.sh
API_URL=<url dari output> bash test/smoke_test.sh
bash deploy/teardown.sh            # hapus resource setelah selesai
```

`deploy.sh` memakai `LabRole` sebagai execution role. Di akun yang punya izin IAM, `sam deploy` akan membuat role sendiri dengan `DynamoDBCrudPolicy` dari template.

## IAM dan keamanan

- Learner Lab tidak mengizinkan bikin role IAM baru, jadi Lambda memakai `LabRole` bawaan lab.
- Lambda hanya menyentuh satu tabel (`TABLE_NAME` dari environment variable).
- Tidak ada credential di kode. Akses ke DynamoDB lewat role.
- API ini sengaja tanpa autentikasi karena hanya untuk demo tugas. Kalau dipakai sungguhan, tambah authorizer (misal JWT atau API key).

## Biaya

DynamoDB memakai mode on-demand (bayar per request), Lambda dan API Gateway bayar per pemanggilan. Untuk skala tugas ini pemakaiannya hampir $0.
