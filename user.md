# Daftar Akun Pengguna (Sistem Prakerin SMK Negeri 3 Tuban)

URL Lokal (Laragon Nginx): **`http://localhost:8084/login`**  
Endpoint Mobile API v1: **`http://localhost:8084/api/v1`** (Android Emulator: `http://10.0.2.2:8084/api/v1`)

---

## 1. Akun Staf, Guru & Pimpinan (Web Dashboard)

| Role | Username | Password | Nama Akun | Keterangan Akses |
| :--- | :--- | :--- | :--- | :--- |
| **Admin Sistem** | `admin` | `admin123` | Administrator Sistem | Master data, surat, nilai, sertifikat, WA blast, multi-zona GPS, reset HP siswa |
| **Admin TU** | `tu` | `tu123` | Staff Tata Usaha | Sama dengan hak akses Admin (`role: admin`) |
| **Pimpinan** | `pimpinan` | `pimpinan123` | Kepala SMK Negeri 3 Tuban | Approval akhir surat penempatan, statistik & laporan eksekutif |
| **Guru Pembimbing** | `guru` | `guru123` | Guru Pembimbing Prakerin | Monitoring siswa bimbingan (RPL), verifikasi jurnal, laporan, koreksi absen, reset HP |
| **Kepala Jurusan** | `kajur` | `kajur123` | Kepala Jurusan RPL | Penempatan magang jurusan RPL, periode magang, penanganan masalah, ujian magang |
| **Guru Penguji** | `penguji` | `penguji123` | Guru Penguji Prakerin | Penilaian ujian sidang magang siswa |

---

## 2. Akun Siswa Demo (Web & Aplikasi Mobile Flutter)

> **Catatan:** Untuk seluruh akun siswa bawaan seeder ( maupun siswa baru yang dibuat tanpa input password khusus), **Username dan Password default adalah NISN siswa tersebut**.

| No | NISN (Username) | Password | Nama Siswa | Jurusan |
| :-: | :--- | :--- | :--- | :---: |
| 1 | `0051234567` | `0051234567` | Rofiqul Wahyu Romadhani | RPL |
| 2 | `0051234568` | `0051234568` | Ahmad Maulana | RPL |
| 3 | `0051234569` | `0051234569` | Siti Nurhaliza | TB |
| 4 | `0051234570` | `0051234570` | Budi Pratama | TKR |
| 5 | `0051234571` | `0051234571` | Dewi Sartika | TB |
| 6 | `0051234572` | `0051234572` | Eko Prasetyo | TPM |
| 7 | `0051234573` | `0051234573` | Fitri Rahmawati | TKI |
| 8 | `0051234574` | `0051234574` | Gunawan Wijaya | TPTU |
| 9 | `0051234575` | `0051234575` | Hana Pertiwi | TKI |
| 10 | `0051234576` | `0051234576` | Indra Kusuma | RPL |

---

## 3. Perintah Seeder (Jika Ingin Mengisi Ulang Akun Default)

Jika database baru dibuat atau kosong, jalankan perintah berikut di root project:

```powershell
php artisan db:seed
```
