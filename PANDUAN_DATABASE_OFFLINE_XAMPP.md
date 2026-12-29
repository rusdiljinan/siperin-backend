# Panduan Menyiapkan Database SIPERIN Offline dengan XAMPP

Panduan ini untuk menyiapkan MySQL lokal melalui XAMPP dan menjalankan backend
SIPERIN agar aplikasi dapat diuji tanpa mengakses server produksi.

## Kondisi sumber proyek

Skema SIPERIN seharusnya dibuat oleh migration Laravel, bukan dengan membuat
tabel satu per satu di phpMyAdmin. Dokumentasi skema tersedia di
[`DOKUMENTASI_DATABASE.md`](./DOKUMENTASI_DATABASE.md) dan
[`DOKUMENTASI_DATABASE_SIPERIN.md`](./DOKUMENTASI_DATABASE_SIPERIN.md).

Pada salinan repository yang menjadi dasar panduan ini, folder `backend/`
tidak berisi source Laravel atau migration, dan tidak ditemukan file dump
`.sql`. Karena itu, langkah migration di bawah baru dapat dijalankan setelah
source backend yang lengkap tersedia di folder tersebut. Jika Anda memiliki
file dump database dari lingkungan lain, gunakan petunjuk **Impor dump SQL**
sebagai gantinya.

## 1. Menyalakan layanan XAMPP

1. Buka **XAMPP Control Panel**.
2. Klik **Start** pada **MySQL**.
3. Apache tidak diperlukan untuk menjalankan Laravel dengan `php artisan serve`.
   Nyalakan Apache hanya jika Anda memang menggunakannya untuk keperluan lain.
4. Buka `http://localhost/phpmyadmin`.

Jika MySQL gagal menyala, periksa apakah port `3306` sedang dipakai oleh layanan
MySQL lain. Jangan mengubah port database di konfigurasi Laravel kecuali port
XAMPP memang sudah diubah.

## 2. Membuat database kosong di phpMyAdmin

Di phpMyAdmin:

1. Pilih **Databases**.
2. Isi nama database `siperin`.
3. Pilih collation `utf8mb4_unicode_ci` jika tersedia.
4. Klik **Create**.

Alternatifnya, jalankan SQL berikut pada tab **SQL**:

```sql
CREATE DATABASE IF NOT EXISTS `siperin`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

Database ini masih kosong. Struktur tabel akan dibuat oleh migration atau
dengan mengimpor dump SQL.

## 3. Membuat tabel menggunakan migration Laravel

Pastikan source backend Laravel lengkap tersedia di
`C:\xampp\htdocs\siperin-backend-master\backend`. Dari PowerShell, jalankan:

```powershell
Set-Location C:\xampp\htdocs\siperin-backend-master\backend
composer install
Copy-Item .env.example .env
```

Edit `backend\.env` dan sesuaikan konfigurasi database lokal:

```dotenv
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=siperin
DB_USERNAME=root
DB_PASSWORD=
```

Konfigurasi di atas memakai nilai default umum XAMPP lokal: user `root` tanpa
password. Jika MySQL XAMPP Anda memakai password atau port berbeda, gunakan
nilai yang sesuai dengan konfigurasi lokal Anda. Jangan gunakan konfigurasi
tanpa password pada server yang dapat diakses jaringan publik.

Lanjutkan dari folder `backend`:

```powershell
php artisan key:generate
php artisan config:clear
php artisan migrate:status
php artisan migrate
```

Periksa tab database `siperin` di phpMyAdmin. Migration Laravel akan membuat
tabel aplikasi dan framework beserta tabel `migrations`. Perintah
`migrate:status` memperlihatkan migration yang sudah atau belum dijalankan.

### Mengisi data contoh

Untuk memasukkan data contoh sesuai seeder proyek:

```powershell
php artisan db:seed
```

Dokumentasi proyek menyebutkan seeder menyediakan akun `admin` dan `user`
dengan password contoh `password123`, lima kategori, lima barang, dan tiga
aktivitas. Gunakan hanya untuk pengujian lokal. Jika seeder dijalankan lebih
dari sekali, data unik yang sudah ada dapat menyebabkan duplikasi.

### Mengulang database dari awal

Untuk menghapus seluruh tabel/data di database `siperin`, lalu membuatnya
kembali dan menjalankan seeder:

```powershell
php artisan migrate:fresh --seed
```

**Peringatan:** perintah ini menghapus semua tabel dan data pada database yang
dituju oleh konfigurasi `.env`. Pastikan `DB_DATABASE=siperin` dan jangan
menjalankannya terhadap database produksi atau database lain yang berisi data
penting. Biasakan memeriksa `.env` sebelum menjalankan perintah ini.

## 4. Alternatif: impor dump SQL melalui phpMyAdmin

Gunakan langkah ini hanya jika Anda memiliki backup `.sql` yang sesuai:

1. Pilih database `siperin` di phpMyAdmin.
2. Buka tab **Import**.
3. Pilih file `.sql`, lalu klik **Import** atau **Go**.
4. Pastikan halaman hasil impor tidak menampilkan error dan tabel muncul di
   panel kiri.

Jangan mengimpor dump ke database yang sudah berisi data, kecuali Anda yakin
dump tersebut aman untuk digabungkan. Untuk membuat database kosong lagi,
hapus dan buat ulang database terlebih dahulu; tindakan ini menghapus data.

## 5. Menjalankan backend dan menghubungkan Flutter

Jalankan backend dari folder `backend`:

```powershell
php artisan serve --host=0.0.0.0 --port=8000
```

Backend akan tersedia pada port `8000`. Untuk memastikan konfigurasi URL
Flutter tidak lagi menunjuk ke server produksi, ubah sementara
`lib/core/constants/api_constants.dart`:

```dart
static const String baseUrl = 'http://127.0.0.1:8000/api';
```

Gunakan alamat yang sesuai dengan tempat Flutter berjalan:

| Tempat menjalankan Flutter | URL dasar API |
|---|---|
| Chrome atau desktop pada PC yang sama | `http://127.0.0.1:8000/api` |
| Emulator Android | `http://10.0.2.2:8000/api` |
| Perangkat fisik pada jaringan lokal yang sama | `http://<IP-PC>:8000/api` |

Untuk perangkat fisik, gunakan alamat IP lokal PC yang menjalankan XAMPP
(misalnya `192.168.1.10`), pastikan firewall mengizinkan port `8000`, dan
hubungkan perangkat serta PC ke jaringan lokal yang sama. Jangan gunakan
`localhost` pada perangkat fisik karena alamat itu menunjuk ke perangkat itu
sendiri.

URL pada source aplikasi saat ini menunjuk ke server produksi. Jika URL tidak
diganti untuk sesi pengujian, aplikasi tetap akan mengirim request ke server
tersebut walaupun MySQL lokal sudah tersedia. Kembalikan URL produksi setelah
selesai menguji secara lokal.

## 6. Pemeriksaan cepat

Di folder `backend`, jalankan:

```powershell
php artisan migrate:status
php artisan route:list --path=api
```

Di phpMyAdmin, pastikan database `siperin` menampilkan tabel domain seperti
`users`, `kategori`, `barang`, `history_aktivitas`, `laporan`, dan `notifikasi`,
serta tabel pendukung Laravel dan `migrations`. Jumlah/struktur final harus
mengikuti migration yang tersedia pada source backend.

## Pemecahan masalah

- **`Access denied for user 'root'`:** periksa `DB_USERNAME` dan
  `DB_PASSWORD` di `backend\.env`.
- **Connection refused / gagal konek:** pastikan MySQL XAMPP aktif dan
  `DB_HOST` serta `DB_PORT` sesuai.
- **Unknown database `siperin`:** buat database pada phpMyAdmin atau pastikan
  `DB_DATABASE` tidak salah ketik.
- **Tabel belum ada:** pastikan source migration tersedia, lalu jalankan
  `php artisan migrate`.
- **Frontend masih memakai server produksi:** periksa kembali
  `ApiConstants.baseUrl` dan mulai ulang aplikasi Flutter.
- **Port `8000` sedang dipakai:** hentikan aplikasi yang memakai port tersebut
  atau jalankan Laravel dengan port lain, lalu samakan port pada URL Flutter.
