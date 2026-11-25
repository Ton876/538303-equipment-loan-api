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

Log Lambda masuk ke CloudWatch Logs. Diagram lengkap ada di `docs/architecture.png`.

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
deploy/deploy.sh       bikin semua resource AWS lewat AWS CLI
deploy/teardown.sh     hapus semua resource (biar kredit tidak kepakai)
test/smoke_test.sh     tes keempat endpoint pakai curl
docs/                  diagram arsitektur dan design brief
evidence/              screenshot dan output tes dari AWS
```

## Rencana deployment

Semua dijalankan di AWS CloudShell dari akun Learner Lab (region `us-east-1`).

1. Start Lab, tunggu indikator AWS hijau, buka CloudShell.
2. `git clone` repo ini.
3. `bash deploy/deploy.sh` (bikin tabel DynamoDB, Lambda, dan API Gateway, lalu menampilkan URL API).
4. `API_URL=<url> bash test/smoke_test.sh` untuk tes koneksi dan CRUD.
5. Ambil screenshot dan simpan outputnya di `evidence/`.
6. `bash deploy/teardown.sh` kalau sudah selesai.

## IAM dan keamanan

- Learner Lab tidak mengizinkan bikin role IAM baru, jadi Lambda memakai `LabRole` bawaan lab.
- Lambda hanya menyentuh satu tabel (`TABLE_NAME` dari environment variable).
- Tidak ada credential di kode. Akses ke DynamoDB lewat role.
- API ini sengaja tanpa autentikasi karena hanya untuk demo tugas. Kalau dipakai sungguhan, tambah authorizer (misal JWT atau API key).

## Biaya

DynamoDB memakai mode on-demand (bayar per request), Lambda dan API Gateway bayar per pemanggilan. Untuk skala tugas ini pemakaiannya hampir $0.
