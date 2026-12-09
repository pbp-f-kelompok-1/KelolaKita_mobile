<div align="center">

# KelolaKita Mobile

**Kelola barang, kurangi sampah.**

<p>
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Django_REST_Framework-A30000?style=for-the-badge&logo=django&logoColor=white" alt="Django REST Framework" />
  <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
</p>

https://github.com/user-attachments/assets/856104c5-52f6-4c89-90e6-ec17002424c7

<p>
  <a href="https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id/">Website KelolaKita</a>
  &nbsp;|&nbsp;
  <a href="https://github.com/pbp-f-kelompok-1/KelolaKita_mobile/releases/latest">Unduh APK</a>
  &nbsp;|&nbsp;
  <a href="https://www.figma.com/design/E6eEv496fcyYML29RvCyhH/KelolaKita_ProyekAkhirSemester_PBP">Desain Figma</a>
  &nbsp;|&nbsp;
  <a href="https://drive.google.com/drive/folders/1NmDfesFAcFmhnZSRc0bOoGTuniO3V893?usp=sharing">Video Promosi</a>
</p>

<p>
  <strong>Kelas</strong> PBP F | <strong>Kelompok</strong> 01
</p>

</div>

## Deskripsi Aplikasi

**KelolaKita** adalah platform digital pengelolaan barang dan sampah yang membantu pengguna menentukan cara penanganan yang tepat berdasarkan jenis dan kondisi barang. Setiap barang yang disetorkan akan melalui pemeriksaan awal untuk menentukan kategori penanganan, yaitu **Recycle, Reduce, atau Reuse**.

Pada kategori **Recycle**, barang yang masih dapat didaur ulang dapat disetorkan melalui kantor KelolaKita atau titik setoran yang tersedia. Pengguna dapat memilih lokasi dan jadwal berdasarkan jarak serta kemudahan pengantaran. Barang yang telah dikumpulkan kemudian disalurkan kepada bank sampah untuk diproses lebih lanjut.

Pada kategori **Reuse**, barang yang masih memiliki nilai guna akan diarahkan untuk digunakan kembali oleh pihak yang membutuhkan. Barang berukuran kecil dapat disetorkan ke titik tertentu atau diantarkan langsung ke panti asuhan yang tersedia pada peta. Sementara itu, barang berukuran besar dapat dialihkan kepada komunitas untuk membantu proses penyaluran kepada pihak yang membutuhkan.

Sementara itu, kategori **Reduce** berfokus pada upaya mengurangi timbulan sampah yang tidak dapat didaur ulang sejak dari sumbernya. KelolaKita mendukung upaya tersebut melalui edukasi, kegiatan komunitas, dan promosi penggunaan produk yang dapat digunakan kembali, seperti tote bag, stainless steel bottle, reusable straw, dan produk ramah lingkungan lainnya.

KelolaKita hadir untuk membantu masyarakat mengelola barang dan sampah dengan lebih terarah. Melalui proses pemeriksaan dan penentuan kategori penanganan, setiap barang dapat diarahkan sesuai dengan kondisi dan potensi pemanfaatannya.

<img src="docs/demo/preview-dua-layar.jpg" alt="Pratinjau KelolaKita Mobile di HP dan di laptop" width="920" />

---

## Menjalankan Platform di Localhost

Ikuti langkah berikut untuk menjalankan aplikasi KelolaKita secara lokal:

1. Pastikan Flutter sudah terpasang, lalu buka terminal pada folder utama proyek.

2. Pastikan Google Chrome terdeteksi sebagai perangkat target:

	```cmd
	flutter devices
	```

    Daftar perangkat akan memuat baris `Chrome (web)`. Dukungan web sudah aktif secara bawaan pada Flutter versi stabil.

3. Jalankan aplikasi di Google Chrome dari root folder proyek:

	```bash
	flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
	```

### Menjalankan di Android Emulator atau Perangkat Fisik (Opsional)

Jika perangkat keras laptop kamu memadai (RAM 16 GB+), kamu juga dapat membuat Android Virtual Device (AVD) melalui Android Studio Device Manager, atau mengaktifkan fitur USB Debugging pada ponsel pintar Android milikmu, lalu menjalankan perintah:

```bash
flutter run
```

---

## Authentication dan Profile (Flutter)

Branch pengerjaan `module/authentication-and-profile`. Buka tab **Profil** untuk
membuat akun, masuk, memulihkan sesi, melihat, mengedit, atau memuat ulang profil
dan keluar. Buka **Pengaturan akun** untuk mengubah kata sandi atau
menonaktifkan akun dengan kata sandi saat ini dan persetujuan eksplisit. Django
menentukan kelayakan penonaktifan dan mempertahankan data terkait. Tampilan
Forest menggunakan tema gelap hijau dan font Plus Jakarta Sans aplikasi.

### Kontrak REST akun

`lib/features/account/account_api.dart` menggunakan API Django REST Framework
di `/api/v1/accounts/`: `csrf/`, `register/`, `login/`, `logout/`,
`me/`, `me/password/`, dan `me/deactivate/`. Semua permintaan akun
menggunakan JSON, session cookie, dan header CSRF untuk metode yang mengubah
data. `GET/PATCH me/` mengembalikan objek akun bertipe dengan profil bersarang.
Kata sandi, cookie, peran, dan poin tidak dapat diubah lewat PATCH profil.

`AccountApi` memakai `AccountTransport` untuk sesi dan CSRF. Shell aplikasi
memiliki satu `AccountController` dan menyediakan kontrak baca-saja
`AuthenticationStateView` untuk integrasi yang dikoordinasikan dengan pemilik
modul. Transport menyimpan cookie native per origin dengan
`flutter_secure_storage` bila cookie memiliki masa berlaku. Sesi browser-close
tetap di memori. Di web, cookie HttpOnly dikelola browser; penyimpanan lokal hanya
menandai sesi yang perlu dipulihkan. **Ingat sesi di perangkat ini** tidak
dicentang secara default. Jika dipilih, Django menetapkan masa sesi 14 hari.
Detail kontrak dan batas integrasi ada di
[panduan autentikasi bersama](docs/authentication/shared-client.md).

### Menjalankan akun pada Android

Jalankan Django pada port 8000 menggunakan environment backend yang sudah ada.
Lalu dari **root repo mobile**:

```powershell
flutter pub get
adb reverse tcp:8000 tcp:8000
flutter run -d <id-perangkat-android> --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Alternatif untuk emulator Android tanpa `adb reverse`: gunakan
`--dart-define=API_BASE_URL=http://10.0.2.2:8000`. Untuk server deployment gunakan
URL HTTPS. Akses HTTP lokal hanya diizinkan oleh manifest debug yang sudah ada.

### Menjalankan akun pada Chrome tanpa mengubah Django

Server Django lokal saat ini belum menambahkan CORS untuk cookie lintas origin.
Gunakan proxy pengembangan yang disertakan agar Flutter Web dan akun Django
diakses dari origin yang sama, dengan pemeriksaan CSRF tetap aktif:

```powershell
# Terminal 1: jalankan Django di repo backend pada port 8000.
# Terminal 2, dari root repo mobile:
flutter build web --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:8080
python tool/serve_local_web.py --django http://127.0.0.1:8000
```

Buka [Flutter lokal](http://127.0.0.1:8080), lalu tab **Profil**. Setelah kode
Flutter diubah, ulangi build. Proxy pengembangan meneruskan GET pada `/accounts/`
dan `/api/`, POST pada `/accounts/` dan `/api/v1/accounts/`, serta PATCH profil
akun. Cakupan ini hanya untuk preview lokal. Deployment Web memerlukan reverse
proxy satu origin atau konfigurasi CORS dengan kredensial, trusted CSRF origin, dan
cookie HTTPS yang sesuai. Pertahankan pemeriksaan CSRF dan keamanan browser.

#### Pratinjau akun sintetis di Windows CMD

Jalankan server Django sementara dari direktori proyek Flutter, di CMD pertama:

```bat
cd /d C:\pbpkelompok\KelolaKita_mobile
..\KelolaKita\env\Scripts\python.exe -B tool\account_test_server.py --backend ..\KelolaKita --port 8765
```

Di CMD kedua, buat build dan jalankan proxy satu origin:

```bat
cd /d C:\pbpkelompok\KelolaKita_mobile
flutter build web --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:8080
..\KelolaKita\env\Scripts\python.exe -B tool\serve_local_web.py --django http://127.0.0.1:8765 --port 8080
```

Di CMD ketiga, buka Chrome yang terpasang:

```bat
start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" http://127.0.0.1:8080
```

Gunakan `127.0.0.1:8080` sebagai origin browser dan API. Pilih **Profil →
Daftar akun**, lalu gunakan nama dan email sintetis seperti `Dara Rimba`,
`dara_preview`, dan `dara@example.test` dengan kata sandi baru khusus
pratinjau. Setelah akun dibuat, buka **Profil → Pengaturan akun**. Coba **Ubah
kata sandi**, lalu periksa bahwa profil tetap terbuka. Keluar dan masuk lagi
dengan kata sandi baru. Buka **Nonaktifkan akun** untuk memeriksa dampak,
pembatalan, dan konfirmasi pada akun sintetis. Tekan **Ctrl+C** di CMD proxy
dan CMD Django untuk menghentikannya. Database sintetis hilang saat server
Django dihentikan.

Jika Flutter melaporkan `Building with plugins requires symlink support` di
Windows, aktifkan **Developer Mode** pada Windows Settings, lalu ulangi
`flutter pub get`. Setelah dependensi sudah terunduh, pemeriksaan dan build web
dapat dijalankan dengan `--no-pub`. Secure storage pada web membutuhkan localhost
atau HTTPS. Dukungan Android minimal mengikuti Flutter SDK (plugin membutuhkan
API 23+); konfigurasi Keychain iOS dan izin jaringan macOS disertakan.

### Pengujian modul akun

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

Tes mencakup kontrak REST/JSON, CSRF dan rotasi cookie, pemulihan sesi, validasi
backend, edit profil, perubahan kata sandi, penonaktifan, logout, pemulihan
setelah hasil permintaan tidak pasti, layar kecil, serta regresi
navigasi Jadwal/Edukasi. Tes integrasi backend bersifat opt-in dan
memakai **database di memori**, tanpa membuka `db.sqlite3` backend:

```powershell
# Terminal 1, dari root repo mobile; gunakan Python environment backend:
..\KelolaKita\env\Scripts\python.exe -B tool/account_test_server.py --backend ..\KelolaKita
# Terminal 2:
flutter test --no-pub --concurrency=1 --dart-define=ACCOUNT_TEST_URL=http://127.0.0.1:8765 --reporter=expanded
```

Server uji menjalankan API Django asli dengan database di memori dan direktori
media sementara. Hentikan server dengan Ctrl+C setelah pengujian. Lokasi virtualenv
backend dapat disesuaikan dengan mesin masing-masing.

QA lokal Section 08 mencatat 70 tes Flutter lulus tanpa kegagalan atau skip,
analyzer bersih, dan build Web berhasil. Lifecycle REST juga lulus terhadap
kandidat Django `4aaaa7b` melalui server sementara. QA ini memverifikasi alur
lokal. Uji perubahan kata sandi secara interaktif di browser, origin HTTPS PWS,
APK, dan perangkat Android tercantum sebagai gate rilis di
[panduan autentikasi bersama](docs/authentication/shared-client.md#release-handoff).

## Anggota Kelompok

| No. | Nama | NPM |
|---|---|---|
| 1 | Glenn Josia Devano | 2506614712 |
| 2 | Ihsan Rafi Ahmad | 2506611326 |
| 3 | Maxwelly F.H. Simatupang | 2506584294 |
| 4 | Rafa Darussalam | 2506538924 |
| 5 | Rayna Kayla Rayvanka | 2506657283 |

---

## Peran Pengguna

### Pengguna

Pengguna merupakan pihak yang ingin menyetorkan barang atau sampah untuk mendapatkan penanganan yang sesuai. Pengguna dapat:

- Melakukan pengajuan penyetoran barang.
- Melihat hasil pemeriksaan dan kategori penanganan.
- Memilih metode penyetoran.
- Memilih lokasi titik setoran.
- Memilih jadwal penyetoran.
- Melihat lokasi panti atau titik penyaluran melalui peta.
- Memantau proses penjemputan dan penanganan barang.
- Mengakses informasi edukasi mengenai pengelolaan barang dan sampah.

### Pengelola KelolaKita

Pengelola merupakan pihak yang bertanggung jawab dalam menjalankan proses pemeriksaan, penyetoran, penjemputan, dan penanganan barang. Pengelola dapat:

- Melakukan pemeriksaan awal terhadap barang.
- Menentukan kategori penanganan barang.
- Mengelola titik setoran.
- Mengelola jadwal penyetoran.
- Mengelola proses penjemputan barang.
- Memverifikasi kondisi dan kategori barang.
- Mengelola proses penyaluran barang.
- Mengelola informasi dan konten edukasi.

### Pihak Mitra

KelolaKita dapat bekerja sama dengan pihak lain dalam proses penanganan barang, antara lain:

- **Bank sampah** untuk proses Recycle.
- **Panti asuhan** dan pihak yang membutuhkan untuk proses Reuse.
- **Komunitas** untuk mendukung proses penyaluran serta kegiatan Reduce dan Reuse.

---

## Daftar Modul

### 1. Authentication / Profile

Modul **Authentication / Profile** digunakan untuk mengelola identitas dan data pengguna KelolaKita.

**Cakupan fitur:**

- Registrasi dan login.
- Pengelolaan profil.
- Data pengguna.
- Informasi akun.
- Pengaturan akun.

**Operasi CRUD:**

| Operasi | Deskripsi |
|---|---|
| Create | Membuat akun dan data profil |
| Read | Melihat data profil |
| Update | Mengubah informasi profil |
| Delete | Menonaktifkan atau menghapus data akun |

**Penanggung Jawab:**  
`Rayna Kayla Rayvanka`

---

### 2. Pemeriksaan & Kategori Penanganan

Modul **Pemeriksaan & Kategori Penanganan** digunakan untuk menentukan metode penanganan berdasarkan jenis dan kondisi barang.

Setiap barang yang akan diproses wajib melalui pemeriksaan awal. Hasil pemeriksaan digunakan untuk menentukan apakah barang termasuk kategori **Recycle, Reduce, atau Reuse**.

**Cakupan fitur:**

- Pemeriksaan jenis barang.
- Pemeriksaan kondisi barang.
- Penentuan kategori penanganan.
- Informasi rekomendasi penanganan.
- Riwayat hasil pemeriksaan.

**Operasi CRUD:**

| Operasi | Deskripsi |
|---|---|
| Create | Membuat data pemeriksaan |
| Read | Melihat hasil pemeriksaan dan kategori penanganan |
| Update | Mengubah hasil pemeriksaan apabila diperlukan |
| Delete | Menghapus data pemeriksaan sesuai kewenangan |

**Penanggung Jawab:**  
`Rafa Darussalam`

---

### 3. Titik Setoran & Lokasi

Modul **Titik Setoran & Lokasi** digunakan untuk mengelola lokasi penyetoran dan membantu pengguna menemukan lokasi yang sesuai.

**Cakupan fitur:**

- Daftar titik setoran.
- Detail lokasi.
- Informasi alamat.
- Pencarian lokasi.
- Filter lokasi.
- Peta interaktif.
- Lokasi panti untuk penyaluran barang Reuse.

**Operasi CRUD:**

| Operasi | Deskripsi |
|---|---|
| Create | Menambahkan titik atau lokasi |
| Read | Melihat daftar, detail, dan lokasi pada peta |
| Update | Mengubah informasi lokasi |
| Delete | Menghapus lokasi yang tidak digunakan |

**Penanggung Jawab:**  
`Maxwelly F.H. Simatupang`

---

### 4. Penyetoran & Penjemputan

Modul **Penyetoran & Penjemputan** digunakan untuk mengatur proses penyetoran barang melalui kantor maupun titik setoran.

Pada metode **Setor ke Kantor**, pengguna membawa barang langsung ke kantor KelolaKita untuk menjalani pemeriksaan dan pengukuran. Setelah itu, barang ditentukan kategori penanganannya sebelum diproses lebih lanjut.

Pada metode **Setor ke Titik**, pengguna memilih lokasi titik setoran, menentukan kategori barang, memilih jadwal, dan melakukan konfirmasi. Setelah barang diletakkan sesuai jadwal, petugas akan melakukan penjemputan pada akhir sesi penyetoran.

Jadwal penyetoran terdiri atas dua sesi:

| Sesi | Waktu |
|---|---|
| Sesi Pagi | 08.00–11.00 |
| Sesi Siang | 13.00–16.00 |

**Operasi CRUD:**

| Operasi | Deskripsi |
|---|---|
| Create | Membuat permintaan penyetoran atau penjemputan |
| Read | Melihat detail dan status penyetoran |
| Update | Mengubah jadwal atau status sesuai kewenangan |
| Delete | Membatalkan permintaan yang masih dapat dibatalkan |

**Penanggung Jawab:**  
`Ihsan Rafi Ahmad`

---

### 5. Penyaluran, Komunitas & Edukasi

Modul **Penyaluran, Komunitas & Edukasi** digunakan untuk mendukung proses penanganan barang, khususnya pada kategori Reuse dan Reduce.

Pada kategori **Reuse**, barang yang masih layak digunakan dapat disalurkan melalui titik setoran, panti asuhan, komunitas, atau pihak lain yang membutuhkan. Barang berukuran besar dapat dialihkan kepada komunitas untuk membantu proses penyaluran.

Pada kategori **Reduce**, kegiatan difokuskan pada upaya mengurangi timbulan sampah melalui edukasi, kegiatan komunitas, kampanye pengurangan sampah, serta penggunaan produk yang dapat digunakan kembali.

**Contoh produk ramah lingkungan:**

- Tote bag.
- Stainless steel bottle.
- Reusable straw.
- Produk reusable lainnya.

**Operasi CRUD:**

| Operasi | Deskripsi |
|---|---|
| Create | Menambahkan data penyaluran, komunitas, atau konten edukasi |
| Read | Melihat informasi penyaluran, komunitas, dan edukasi |
| Update | Mengubah informasi yang tersedia |
| Delete | Menghapus data yang sudah tidak digunakan |

**Penanggung Jawab:**  
`Glenn Josia Devano`

---

## Alur Utama Sistem

KelolaKita menerapkan **pemeriksaan awal sebagai tahap utama sebelum barang diproses lebih lanjut**. Pengguna terlebih dahulu mengajukan barang yang ingin disetorkan. Barang tersebut kemudian diperiksa berdasarkan jenis dan kondisinya untuk menentukan kategori penanganan yang paling sesuai, yaitu Recycle, Reduce, atau Reuse.

Untuk barang yang masuk kategori **Recycle**, pengguna dapat memilih untuk menyetorkannya langsung ke kantor KelolaKita atau ke titik setoran yang tersedia. Jika memilih titik setoran, pengguna menentukan lokasi dan jadwal penyetoran. Setelah barang ditempatkan sesuai jadwal, petugas melakukan penjemputan dan membawa barang tersebut untuk diproses lebih lanjut sebelum disalurkan ke bank sampah.

Barang yang masuk kategori **Reuse** akan diarahkan untuk digunakan kembali. Barang berukuran kecil dapat disetorkan ke titik atau diantarkan langsung ke panti asuhan yang tersedia. Barang berukuran besar dapat disalurkan melalui komunitas agar dapat diteruskan kepada pihak yang membutuhkan.

Sementara itu, barang yang termasuk kategori **Reduce** tidak diarahkan ke proses daur ulang, tetapi ditangani melalui pendekatan pengurangan sampah. Pengguna akan mendapatkan informasi, edukasi, dan alternatif penggunaan produk yang dapat digunakan kembali. Komunitas juga dapat berperan dalam mendukung kegiatan dan kampanye untuk mengurangi timbulan sampah dari sumbernya.

Dengan alur tersebut, KelolaKita tidak hanya berfungsi sebagai tempat penyetoran barang, tetapi juga sebagai platform yang membantu pengguna menentukan **langkah penanganan yang sesuai untuk setiap barang berdasarkan jenis, kondisi, dan potensi pemanfaatannya**.

---

## Public API

KelolaKita menggunakan **ekosistem OpenStreetMap** untuk mendukung fitur yang membutuhkan informasi lokasi dan peta. Integrasi ini digunakan terutama pada modul **Titik Setoran & Lokasi**, serta mendukung proses penyetoran dan penyaluran barang berbasis lokasi.

### OpenStreetMap

**OpenStreetMap (OSM)** digunakan sebagai sumber peta dasar dan informasi geografis pada aplikasi KelolaKita. Peta digunakan untuk menampilkan lokasi titik setoran, kantor KelolaKita, serta lokasi penyaluran seperti panti yang berkaitan dengan proses Reuse. Informasi geografis tersebut membantu pengguna dalam melihat dan memilih lokasi yang sesuai berdasarkan kebutuhan penyetoran atau penyaluran barang.

Data titik setoran dan lokasi lain yang dikelola oleh KelolaKita tetap disimpan dalam database aplikasi. OpenStreetMap digunakan sebagai pendukung untuk menyediakan informasi geografis dan menampilkan peta pada antarmuka aplikasi.

Dokumentasi resmi:  
[OpenStreetMap API](https://wiki.openstreetmap.org/wiki/API)

### Nominatim

**Nominatim** digunakan oleh KelolaKita sebagai layanan **geocoding** untuk mengubah alamat atau nama lokasi menjadi koordinat geografis berupa latitude dan longitude. Layanan ini terutama digunakan ketika pengelola menambahkan atau memperbarui data titik setoran. Alamat yang dimasukkan akan diproses menggunakan Nominatim untuk memperoleh koordinat yang kemudian disimpan bersama data lokasi dan digunakan untuk menempatkan titik tersebut pada peta.

Penggunaan Nominatim membantu KelolaKita dalam menghubungkan informasi alamat dengan posisi geografis sehingga lokasi titik setoran dapat ditampilkan secara akurat pada peta dan digunakan dalam fitur pencarian lokasi.

Dokumentasi resmi:  
[Nominatim](https://nominatim.org/)

### Leaflet.js

**Leaflet.js** digunakan sebagai library JavaScript untuk menampilkan dan mengelola **peta interaktif** pada website KelolaKita. Leaflet memungkinkan aplikasi menampilkan marker lokasi, popup informasi, perpindahan dan pembesaran peta, serta interaksi lain yang dibutuhkan untuk membantu pengguna menemukan titik setoran dan lokasi penyaluran.

Dalam implementasinya, Leaflet digunakan bersama OpenStreetMap sebagai peta dasar. Koordinat yang diperoleh dari data lokasi KelolaKita maupun hasil geocoding Nominatim kemudian digunakan untuk menampilkan posisi masing-masing lokasi pada peta.

Dokumentasi resmi:  
[Leaflet.js](https://leafletjs.com/)

### Integrasi Public API

Ketiga teknologi tersebut digunakan secara saling melengkapi dalam fitur berbasis lokasi KelolaKita. **Nominatim** membantu memperoleh koordinat dari alamat, **OpenStreetMap** menyediakan peta dasar dan informasi geografis, sedangkan **Leaflet.js** digunakan untuk menampilkan peta tersebut secara interaktif pada website.

Integrasi ini terutama mendukung fitur pencarian dan pemilihan titik setoran, penampilan lokasi pada peta, serta proses penyaluran barang Reuse berdasarkan lokasi. KelolaKita tetap menyimpan data domain seperti titik setoran, jadwal, status penyetoran, dan informasi penyaluran pada database internal aplikasi.

---

## Ringkasan Fitur Utama

- Pemeriksaan awal barang sebelum diproses.
- Klasifikasi barang menjadi Recycle, Reduce, atau Reuse.
- Pilihan setor ke kantor atau titik setoran.
- Pemilihan lokasi dan jadwal penyetoran.
- Sistem penjemputan dari titik setoran.
- Peta untuk membantu pengguna menemukan lokasi.
- Penyaluran barang Reuse kepada pihak yang membutuhkan.
- Dukungan komunitas untuk proses Reduce dan Reuse.
- Edukasi mengenai pengelolaan dan pengurangan sampah.
- Informasi produk yang dapat digunakan kembali.
- Pengelolaan proses penanganan oleh pengelola KelolaKita.

---

## Tujuan Proyek

KelolaKita bertujuan membangun platform digital yang membantu masyarakat mengelola barang dan sampah dengan lebih terarah. Melalui proses pemeriksaan awal dan klasifikasi **Recycle, Reduce, dan Reuse**, setiap barang dapat diarahkan menuju metode penanganan yang sesuai dengan jenis dan kondisinya.

Platform ini diharapkan dapat membantu masyarakat membangun kebiasaan pengelolaan barang yang lebih bertanggung jawab sekaligus mempermudah proses penyetoran, penyaluran, dan edukasi mengenai pengelolaan sampah.

---

| Name | Link |
|---|---|
| Figma Design | [Edukasi Mobile](https://www.figma.com/design/E6eEv496fcyYML29RvCyhH?node-id=230-759) |
| Deployment | [KelolaKita PWS](https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id) |

## Integrasi Data Aplikasi Mobile dan Website (PWS)

Implementasi penuh modul **Penyaluran, Komunitas & Edukasi** (`Glenn Josia Devano`) pada branch `module/penyaluran-komunitas-edukasi` di [repo KelolaKita](https://github.com/pbp-f-kelompok-1/KelolaKita) dan [repo KelolaKita_mobile](https://github.com/pbp-f-kelompok-1/KelolaKita_mobile) membaca serta mengelola data melalui Django REST Framework.

### Endpoint Publik

| Endpoint | Fungsi & Query |
|---|---|
| `GET /api/education/articles/` | Daftar artikel terbit; mendukung `?q=` (judul), `?category=`, dan pagination |
| `GET /api/education/articles/<slug>/` | Detail isi artikel terbit |
| `GET /api/education/events/` | Agenda terbit mendatang beserta info lokasi |
| `GET /api/education/events/<id>/` | Detail agenda terbit beserta alamat & jam pelaksanaan |
| `GET /api/education/distributions/` | Catatan penyaluran tersalurkan beserta agregasi `stats` (`total_records`, `total_quantity`, `total_destinations`) |
| `GET /api/education/partners/` | Direktori panti asuhan & komunitas aktif; mendukung `?q=` dan `?category=` |

### Endpoint Pengelola (Staff Aktif, Session + CSRF)

| Endpoint | Fungsi |
|---|---|
| `GET /api/education/staff/status/` | Status sesi & izin `is_staff` aktif |
| `GET /api/education/staff/locations/` | Pilihan lokasi aktif (`?scope=partners` untuk tujuan penyaluran, `?include=<uuid>` saat edit) |
| `GET / POST /api/education/manage/articles/` & `PATCH / DELETE .../<id>/` | CRUD artikel oleh pengelola |
| `GET / POST /api/education/manage/events/` & `PATCH / DELETE .../<id>/` | CRUD agenda komunitas oleh pengelola |
| `GET / POST /api/education/manage/distributions/` & `PATCH / DELETE .../<id>/` | CRUD catatan penyaluran oleh pengelola |

### Menjalankan dan Menguji Integrasi

- **Lokal (Django + Flutter Web/Android):** jalankan Django (`python manage.py runserver`), lalu jalankan Flutter dengan `--dart-define=API_BASE_URL=http://127.0.0.1:8000` (untuk Android emulator/perangkat fisik via USB, aktifkan `adb reverse tcp:8000 tcp:8000`).
- **Live PWS:** jalankan Flutter dengan `--dart-define=API_BASE_URL=https://rafa-darussalam-kelolakita.pws.cs.ui.ac.id`.
- **Verifikasi kode & tes Flutter:**

```bash
flutter analyze
flutter test
```

## Modul Beranda

Modul **Beranda** (`lib/features/home/`) menjadi tab pembuka `AppShell` yang terhubung langsung ke tab aplikasi lain dan halaman detail Edukasi:

- **Ikon 3D & aset visual:** memakai aset matte-clay 3D lokal di `assets/images/home/icons/` (`home_brand_leaf.png`, `home_submit.png`, `home_location.png`, `home_schedule.png`, `home_reuse.png`, `home_spark.png`), ilustrasi hero `assets/images/home/forest-hero.webp`, serta ikon 3D modul Edukasi (`assets/images/education/icons/`).
- **Sumber data & status akun:** `HomeRepository` memuat ringkasan dampak dan sorotan terbaru secara paralel dari endpoint publik `/api/education/distributions/`, `/api/education/partners/`, `/api/education/articles/`, dan `/api/education/events/` lewat `EducationApi`, serta mendengarkan `AccountController` secara langsung untuk sapaan `HomeHeader` dan banner `HomeMemberBanner` (peran `Warga`, `Pengelola`, atau `Mitra` beserta poin).
- **Desain responsif & fallback:** menyesuaikan tata letak dari `320×568` (skala teks `1.25x` dan `2.0x`), ponsel `390×844`, tablet `600×900` & `1024×768`, desktop `1280×800`, hingga fullscreen `1728×1080`, dengan indikator terstruktur ketika offline maupun saat `API_BASE_URL` belum dikonfigurasi.
- **Pengujian:** mencakup unit test `test/features/home/home_repository_test.dart` dan widget/multi-viewport test `test/features/home/home_page_test.dart`.

## AI Disclosure

Dalam pengembangan KelolaKita, kelompok menggunakan beberapa perangkat AI sebagai **alat bantu** untuk mendukung proses eksplorasi ide, implementasi, debugging, pengujian, dan dokumentasi. Seluruh keputusan akhir, integrasi kode, serta validasi hasil tetap dilakukan oleh anggota kelompok.

### Tools yang Digunakan

| Tool | Tujuan Penggunaan |
|---|---|
| ChatGPT | Brainstorming fitur, penyusunan dokumentasi, dan bantuan troubleshooting |
| OpenAI Codex | Saran implementasi, refactoring, penyusunan test case, dan analisis perubahan kode |
| Claude Code | Bantuan implementasi modul, penelusuran codebase, debugging, dan code review |
| DeepSeek V4.1 Flash | Alternatif analisis solusi, debugging, dan pemeriksaan logika program |
| Gemini | Pemberian alternatif pendekatan, review kode, dan penyempurnaan dokumentasi |
| Figma AI | Eksplorasi layout, komponen, dan konsistensi awal design system |

### Ruang Lingkup Penggunaan

AI digunakan untuk membantu kegiatan berikut:

- mengeksplorasi alternatif desain dan alur fitur;
- memberikan saran struktur model, form, view, template, dan JavaScript;
- membantu menemukan penyebab error dan kemungkinan solusi;
- menyusun atau memperluas unit test;
- membantu merapikan dokumentasi teknis;
- memberikan masukan saat proses refactoring dan integrasi antarmodul.

Secara umum, kelompok memberikan konteks modul, ruang lingkup file, kebutuhan fitur, batasan keamanan, dan hasil yang diharapkan. Permintaan dipecah menjadi tugas-tugas kecil agar keluaran dapat diperiksa sebelum digabungkan ke codebase utama.

### Verifikasi dan Perbaikan Manual

Keluaran AI tidak langsung digunakan tanpa pemeriksaan. Kelompok melakukan:

- pemeriksaan perubahan melalui Git diff dan Pull Request;
- penyesuaian manual terhadap struktur dan konvensi codebase;
- pemeriksaan ulang URL, validasi form, autentikasi, dan otorisasi;
- penyelesaian conflict serta integrasi dengan modul anggota lain;
- pengujian melalui `manage.py check`, unit test, dan pengujian manual di browser;
- pemeriksaan responsivitas, konsistensi design system, serta hasil build Tailwind.

### Keterbatasan AI

Perangkat AI dapat menghasilkan asumsi yang tidak sesuai dengan kondisi branch terbaru, nama URL atau dependensi yang keliru, perubahan yang terlalu luas, maupun kode yang terlihat benar tetapi belum terintegrasi. Perbedaan rekomendasi antartools juga dapat terjadi. Oleh karena itu, kelompok membandingkan keluaran AI dengan kebutuhan proyek, dokumentasi resmi, kondisi codebase, dan hasil pengujian sebelum menerima suatu perubahan.

AI tidak diberi kewenangan untuk menentukan keputusan produk atau melakukan merge dan deployment tanpa pemeriksaan anggota kelompok. Kredensial, password, token, serta data sensitif produksi tidak dimasukkan ke dalam prompt.

## Batasan dan Pengembangan Lanjutan

- Persistensi file media pada environment PWS masih perlu diverifikasi untuk penggunaan jangka panjang.
- Penghapusan file gambar lama belum seluruhnya otomatis ketika record dihapus.
- Modul tertentu masih menggunakan otorisasi group-level dan dapat dikembangkan menjadi object-level permission yang lebih granular.
- Penghapusan akun secara mandiri belum diekspos sebagai fitur publik; penghapusan `User` oleh pengelola menghapus `Profile` terkait melalui `CASCADE`.
- Audit log, rate limiting, notifikasi, dan soft delete dapat ditambahkan pada iterasi berikutnya.
- Pipeline CI/CD otomatis belum tersedia; deployment saat ini dilakukan secara manual setelah review dan pengujian.

---

KelolaKita Mobile dikembangkan sebagai Proyek Akhir Semester mata kuliah Pemrograman Berbasis Platform, Fakultas Ilmu Komputer, Universitas Indonesia.
